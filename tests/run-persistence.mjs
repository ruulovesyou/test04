// tests/run-persistence.mjs
// Standalone runner that executes tests/verify-persistence.luau with dist/SubUI.lua
// in a single Luau chunk so mock globals (UDim2, Color3, Instance, game, task) apply.

import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const __filename = fileURLToPath(import.meta.url);
const rootDir = path.resolve(path.dirname(__filename), "..");
const bundlePath = path.join(rootDir, "dist", "SubUI.lua");
const testPath = path.join(rootDir, "tests", "verify-persistence.luau");

const defaultLuau = [
    path.resolve(process.cwd(), ".tools/luau/luau.exe"),
    path.resolve(process.cwd(), ".tools/luau/luau"),
].find((p) => fs.existsSync(p)) || "luau";
const luauBin = process.env.LUAU_BIN || (fs.existsSync(defaultLuau) ? defaultLuau : "luau");

const bundleSource = fs.readFileSync(bundlePath, "utf8").replace("return __require(__getNode('src'))", "return __require(__getNode('src')), __require");
const testSource = fs.readFileSync(testPath, "utf8");

const needle = 'local SubUI = require("./dist/SubUI")';
if (!testSource.includes(needle)) {
  console.error(`Expected '${needle}' in ${testPath}`);
  process.exit(1);
}

const combined = testSource.replace(
  needle,
  () => `local SubUI, fixtureRequire = (function()\n${bundleSource}\nend)()`
);

const tmpFile = path.join(os.tmpdir(), `subui-persist-${process.pid}-${Date.now()}.luau`);
fs.writeFileSync(tmpFile, combined, "utf8");

try {
  const res = spawnSync(luauBin, [tmpFile], { stdio: "inherit" });
  if (res.error) {
    console.error(res.error.message);
  }
  process.exitCode = res.status ?? 1;
} finally {
  try {
    fs.unlinkSync(tmpFile);
  } catch {}
}
