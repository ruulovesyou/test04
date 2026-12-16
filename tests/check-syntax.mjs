import fs from "node:fs";
import path from "node:path";
import {spawnSync} from "node:child_process";
const compiler = process.env.LUAU_COMPILE || path.join(path.dirname(process.env.LUAU_BIN || "luau"), "luau-compile");
const files = ["example.lua", "testingfeatures.lua", ...["src","tests","dist"].flatMap(dir =>
  fs.readdirSync(dir, {recursive:true}).filter(f=>/\.luau?$/.test(f)).map(f=>path.join(dir,f)))];
for (const file of files) {
  const r = spawnSync(compiler, ["--binary", file], {stdio:["ignore","ignore","inherit"]});
  if (r.error) throw r.error;
  if (r.status !== 0) throw Error("Syntax failure " + file);
}
console.log(files.length, "Luau files compiled");
