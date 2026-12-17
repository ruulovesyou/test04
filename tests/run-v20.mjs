// tests/run-v20.mjs
// SubUI V20 test runner: executes verify-v20-p1..p8.luau and syntax-checks live-only client suites (D6).

import { suiteStatus } from "./suite-status.mjs";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const __filename = fileURLToPath(import.meta.url);
const rootDir = path.resolve(path.dirname(__filename), "..");
const bundlePath = path.join(rootDir, "dist", "SubUI.lua");

const defaultLuau = [
    path.resolve(process.cwd(), ".tools/luau/luau.exe"),
    path.resolve(process.cwd(), ".tools/luau/luau"),
].find((p) => fs.existsSync(p)) || "luau";
const luauBin = process.env.LUAU_BIN || (fs.existsSync(defaultLuau) ? defaultLuau : "luau");

const args = process.argv.slice(2);
const phases = args.filter(a=>/^[1-8]$/.test(a)).map(Number);
const emitIdx = args.indexOf("--emit-live");
if (emitIdx !== -1 && args[emitIdx + 1]) {
    const outDir = path.resolve(args[emitIdx + 1]);
    fs.mkdirSync(outDir, { recursive: true });
    for (const live of ["verify-overlays.luau", "verify-loadstring.luau"]) {
        const src = fs.readFileSync(path.join(rootDir, "tests", live), "utf8");
        fs.writeFileSync(path.join(outDir, `live-${live}`), src, "utf8");
    }
    console.log(`Emitted live client harnesses to ${outDir}`);
}

const bundleSource = fs.readFileSync(bundlePath, "utf8");
const needle = 'local SubUI = require("./dist/SubUI")';
const compSrc = fs.readFileSync(path.join(rootDir, "tests", "verify-components.luau"), "utf8");
const mockPreamble = compSrc.slice(0, compSrc.indexOf(needle));

let passed = 0;
let failed = 0;
let blocked = 0;
let unverified = 0;

for (let p = 1; p <= 8; p++) {
    if (phases.length && !phases.includes(p)) continue;
    const name = `verify-v20-p${p}.luau`;
    const full = path.join(rootDir, "tests", name);
    if (!fs.existsSync(full)) throw Error("Missing suite " + full);
    let src = fs.readFileSync(full, "utf8");
    // Resolve fixture imports through the actual bundled loader, including transitive dependencies.
    const fixtureBundle = bundleSource.replace("return __require(__getNode('src'))",
        "return __require(__getNode('src')), __require");
    src = src.replace(needle, () => mockPreamble + "\nlocal SubUI, fixtureRequire = (function()\n" + fixtureBundle + "\nend)()" +
            (/(?:childRole|descRole)\(/.test(src) ? "\n"+fs.readFileSync("tests/fixture-roles.luau","utf8") : ""))
        .replace(/require\("\.\/src\/([^"]+)"\)/g, (_, rel) => 'fixtureRequire("src/'+rel+'")');
    const tmp = path.join(os.tmpdir(), `subui-v20-p${p}-${Date.now()}.luau`);
    fs.writeFileSync(tmp, src, "utf8");
    const res = spawnSync(luauBin, [tmp], { stdio: "inherit" });
    try { fs.unlinkSync(tmp); } catch {}
    if (suiteStatus(res) === "blocked") {
        blocked++;
        console.error("BLOCKED:", name, res.error?.code || res.status);
    } else if (res.status === 0) {
        passed++;
    } else {
        failed++;
        console.error(`FAILED: ${name} (exit ${res.status})`);
    }
}

// D6: Live-only suites (syntax-compiled only, never marked passed headlessly)
const luauCompile = process.env.LUAU_COMPILE || path.join(path.dirname(luauBin), "luau-compile");
for (const live of ["verify-overlays.luau", "verify-loadstring.luau"]) {
    const full = path.join(rootDir, "tests", live);
    if (!fs.existsSync(full)) throw Error("Missing suite " + full);
    const res = spawnSync(luauCompile, ["--null", full], { encoding: "utf8" });
    if (suiteStatus(res) === "blocked") {
        blocked++;
        console.error("BLOCKED:", live, res.error?.code || res.status);
    } else if (res.status === 0) {
        console.log(`[UNVERIFIED (live-only)] ${live}: syntax OK; requires Roblox client execution`);
        unverified++;
    } else {
        console.error(`FAILED syntax check: ${live}`);
        failed++;
    }
}

console.log(`\nV20 Runner Summary: ${passed} passed, ${failed} failed, ${blocked} blocked, ${unverified} unverified (live-only)`);
process.exit(failed ? 1 : blocked ? 2 : 0);
