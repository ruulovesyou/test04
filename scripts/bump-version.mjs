import fs from "node:fs";
import path from "node:path";

const root = process.cwd();
const args = process.argv.slice(2);
const dryRun = args.includes("--dry-run");
const toIdx = args.indexOf("--to");
const explicitTo = toIdx >= 0 ? args[toIdx + 1] : null;

const initPath = path.join(root, "src/init.lua");
const initSrc = fs.readFileSync(initPath, "utf8");
const match = initSrc.match(/\bVersion = "(\d+)\.(\d+)"/);
if (!match) throw new Error("Could not parse Version = \"X.Y\" in src/init.lua");

const oldMajor = Number(match[1]);
const oldMinor = Number(match[2]);
const oldVer = `${oldMajor}.${oldMinor}`;

let newVer;
if (explicitTo) {
    if (!/^\d+\.\d+$/.test(explicitTo)) throw new Error(`Invalid --to version: ${explicitTo}`);
    newVer = explicitTo;
} else {
    const nextMinor = oldMinor + 1;
    const nextMajor = nextMinor >= 10 ? oldMajor + 1 : oldMajor;
    const wrappedMinor = nextMinor >= 10 ? 0 : nextMinor;
    newVer = `${nextMajor}.${wrappedMinor}`;
}

if (newVer === oldVer) {
    console.log(`Version already ${newVer}; nothing to bump.`);
    process.exit(0);
}

const now = new Date();
const pad2 = (n) => String(n).padStart(2, "0");
const today = `${now.getFullYear()}-${pad2(now.getMonth() + 1)}-${pad2(now.getDate())}`;

const escapeRe = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
const oldRe = escapeRe(oldVer);

const textEdits = [
    ["src/init.lua", [[new RegExp(`(\\bVersion = ")${oldRe}(")`), `$1${newVer}$2`]]],
    ["src/utility/security.lua", [[new RegExp(`(snap\\.subuiVersion = ")${oldRe}(")`), `$1${newVer}$2`]]],
    ["tests/verify.luau", [[new RegExp(`(assertEq\\(SubUI\\.Version, ")${oldRe}(")`), `$1${newVer}$2`]]],
    ["tests/verify-v20-p8.luau", [
        [new RegExp(`(assertEq\\(SubUI\\.Version, ")${oldRe}(")`), `$1${newVer}$2`],
        [new RegExp(`(Version bumped to )${oldRe}\\b`), `$1${newVer}`],
    ]],
    ["tests/verify-v3-zerotrust.luau", [
        [new RegExp(`(SubUI\\.Version, ")${oldRe}(")`), `$1${newVer}$2`],
        [new RegExp(`(SubUI\\.Version == )${oldRe}\\b`), `$1${newVer}`],
        [new RegExp(`(diag\\.subuiVersion, ")${oldRe}(")`), `$1${newVer}$2`],
        [new RegExp(`(diag\\.subuiVersion == )${oldRe}\\b`), `$1${newVer}`],
        [new RegExp(`(return "Version: )${oldRe}(\\\\n)`, "g"), `$1${newVer}$2`],
        [new RegExp(`(umState\\.remoteVersion, ")${oldRe}(")`), `$1${newVer}$2`],
    ]],
    ["liveupdate.md", [
        [new RegExp(`^(Version: )${oldRe}(?=\\r?$)`, "m"), `$1${newVer}`],
        [new RegExp(`(SubUI V)${oldRe}\\b`, "g"), `$1${newVer}`],
    ]],
    ["README.md", [
        [new RegExp(`(SubUI V)${oldRe}\\b`, "g"), `$1${newVer}`],
        [new RegExp(`(Version-)${oldRe}(-)`, "g"), `$1${newVer}$2`],
        [new RegExp(`(\\?v=)${oldRe}\\b`, "g"), `$1${newVer}`],
    ]],
    ["Documentation.md", [[new RegExp(`(SubUI V)${oldRe}\\b`, "g"), `$1${newVer}`]]],
    ["example.lua", [
        [new RegExp(`(SubUI V)${oldRe}\\b`, "g"), `$1${newVer}`],
        [new RegExp(`(SubUI\\.Version == ")${oldRe}(")`, "g"), `$1${newVer}$2`],
    ]],
];

const changed = [];
for (const [relPath, rules] of textEdits) {
    const absPath = path.join(root, relPath);
    if (!fs.existsSync(absPath)) continue;
    const orig = fs.readFileSync(absPath, "utf8");
    let next = orig;
    for (const [re, rep] of rules) {
        next = next.replace(re, rep);
    }
    if (next !== orig) {
        if (!dryRun) fs.writeFileSync(absPath, next, "utf8");
        changed.push(relPath);
    }
}

const updatesPath = path.join(root, "updates.json");
if (fs.existsSync(updatesPath)) {
    const raw = fs.readFileSync(updatesPath, "utf8");
    const eol = raw.includes("\r\n") ? "\r\n" : "\n";
    const parsed = JSON.parse(raw);
    let touched = false;
    if (typeof parsed.Latest === "string" && parsed.Latest === oldVer) {
        parsed.Latest = newVer;
        touched = true;
    }
    if (Array.isArray(parsed.Releases)) {
        const targetRel = parsed.Releases.find((r) => r && r.Version === oldVer) || parsed.Releases[0];
        if (targetRel) {
            if (targetRel.Version !== newVer) {
                targetRel.Version = newVer;
                touched = true;
            }
            if (targetRel.Date !== today) {
                targetRel.Date = today;
                touched = true;
            }
        }
    }
    if (touched) {
        const out = JSON.stringify(parsed, null, 2).replace(/\n/g, eol) + eol;
        if (!dryRun) fs.writeFileSync(updatesPath, out, "utf8");
        changed.push("updates.json");
    }
}

console.log(`${dryRun ? "[DRY-RUN] " : ""}Bumped SubUI ${oldVer} -> ${newVer} (${today}) across ${changed.length} files:`);
for (const f of changed) console.log(`  - ${f}`);
