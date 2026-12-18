import fs from "node:fs";
import {spawnSync} from "node:child_process";
const read = name => fs.readFileSync(name, "utf8").replaceAll("\r\n", "\n");
const bundle = read("dist/SubUI.lua").replace("return __require(__getNode('src'))", "return __require(__getNode('src')), __require");
const marker = 'local SubUI = require("./dist/SubUI")';
const harness = read("tests/verify-components.luau").split("-- 1. Style Precedence")[0];
const disk = read("tests/verify-persistence.luau").split('print("[1/7]')[0];
let failed = 0;
const selected = new Set(process.argv.slice(2).map(name => "regression-"+name+".luau"));
const files = fs.readdirSync("tests").filter(f=>/^regression-.*\.luau$/.test(f) && (!selected.size || selected.has(f))).sort();
if (selected.size && selected.size !== files.length) throw Error("Unknown recovery suite");
for (const file of files) {
  const base = file.includes("config") ? disk : harness;
  if (!base.includes(marker)) throw Error("Missing harness boundary");
  const example = file === "regression-showcase.luau" ? "local function launch(...)\n" + read("example.lua") + "\nend\n" : "";
  const source = base.replace(marker, () => "local function loadFixtureBundle()\n"+bundle+"\nend\nlocal SubUI, fixtureRequire = loadFixtureBundle()\n"+read("tests/controlled-time.luau")) + "\n" + (/(?:childRole|descRole)\(/.test(read("tests/"+file)) ? read("tests/fixture-roles.luau")+"\n" : "") + example + read("tests/"+file);
  const tmp = "build/"+process.pid+"-"+file;
  fs.mkdirSync("build",{recursive:true});
  fs.writeFileSync(tmp, source, {flag:"wx"});
  try {
    const r=spawnSync(process.env.LUAU_BIN || "luau",[tmp],{stdio:"inherit"});
    if(r.error) throw r.error;
    if(r.status!==0) failed++;
    console.log(file, "exit", r.status);
  } finally { fs.unlinkSync(tmp); }
}
console.log("Recovery suites:", files.length-failed, "passed,", failed, "failed");
process.exitCode=failed || files.length===0 ? 1 : 0;
