// tests/run-bench.mjs
// Deterministic headless performance benchmark runner for SubUI (pre-V2 vs SecureMode V2)

import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const __filename = fileURLToPath(import.meta.url);
const rootDir = path.resolve(path.dirname(__filename), "..");
const bundlePath = process.argv[2] ? path.resolve(process.argv[2]) : path.join(rootDir, "dist", "SubUI.lua");
const benchPath = path.join(rootDir, "tests", "bench-security.luau");

const defaultLuau = [
    path.resolve(process.cwd(), ".tools/luau/luau.exe"),
    path.resolve(process.cwd(), ".tools/luau/luau"),
    path.resolve(process.cwd(), "../Bloosoom UI/.tools/luau/luau.exe"),
].find((p) => fs.existsSync(p)) || "luau";
const luauBin = process.env.LUAU_BIN || (fs.existsSync(defaultLuau) ? defaultLuau : "luau");

const bundleSource = fs.readFileSync(bundlePath, "utf8");
const benchSource = fs.readFileSync(benchPath, "utf8");

const needle = 'local SubUI = require("./dist/SubUI")';
if (!benchSource.includes(needle)) {
  console.error(`Expected '${needle}' in ${benchPath}`);
  process.exit(1);
}

const combined = benchSource.replace(
  needle,
  () => `local SubUI = (function()\n${bundleSource}\nend)()`
);

const tmpFile = path.join(os.tmpdir(), `subui-bench-${process.pid}-${Date.now()}.luau`);
fs.writeFileSync(tmpFile, combined, "utf8");

try {
  const res = spawnSync(luauBin, [tmpFile], { stdio: "inherit" });
  if (res.error) {
    console.error(res.error.message);
    process.exit(1);
  }
  process.exit(res.status ?? 1);
} finally {
  try {
    fs.unlinkSync(tmpFile);
  } catch {}
}
