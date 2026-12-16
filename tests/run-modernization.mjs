import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";

const root = process.cwd();
const luauBin = process.env.LUAU_BIN || "luau";

const persistSrc = fs.readFileSync(path.join(root, "tests/verify-persistence.luau"), "utf8");
const header = persistSrc.split('print("[1/7]')[0];
const bundleSrc = fs.readFileSync(path.join(root, "dist/SubUI.lua"), "utf8");
const testSrc = fs.readFileSync(path.join(root, "tests/verify-modernization.luau"), "utf8")
  .replace('local SubUI = require("./dist/SubUI")', "");

const combined = [
  header.replace('local SubUI = require("./dist/SubUI")', () => `local SubUI = (function()\n${bundleSrc}\nend)()`),
  testSrc,
].join("\n");

const tmpFile = path.join(os.tmpdir(), `subui-modern-${process.pid}-${Date.now()}.luau`);
fs.writeFileSync(tmpFile, combined, "utf8");
try {
  const res = spawnSync(luauBin, [tmpFile], { stdio: "inherit" });
  if (res.error) throw res.error;
  process.exit(res.status ?? 1);
} finally {
  if (fs.existsSync(tmpFile)) fs.unlinkSync(tmpFile);
}
