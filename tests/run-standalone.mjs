import fs from "node:fs";
import {spawnSync} from "node:child_process";
const read = f => fs.readFileSync(f, "utf8").replaceAll("\r\n","\n");
const harness = read("tests/verify-components.luau").split('local SubUI = require("./dist/SubUI")')[0];
const tmp = "subui-showcase-" + process.pid + ".luau";
fs.writeFileSync(tmp, harness + "\nlocal demo = (function()\n" + read("dist/Showcase.lua") +
  "\nend)()\nassert(#demo._tabs == 8)\ndemo:Unload()\nassert(demo:GetResourceCounts().connections == 0)\n", {flag:"wx"});
try {
  const r = spawnSync(process.env.LUAU_BIN || "luau", [tmp], {stdio:"inherit"});
  if (r.error) throw r.error;
  process.exitCode = r.status ?? 1;
} finally { fs.unlinkSync(tmp); }
