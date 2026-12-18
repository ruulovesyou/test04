import fs from "node:fs";
import {spawnSync} from "node:child_process";
const read = f => fs.readFileSync(f, "utf8");
const fixture = process.argv[2];
if (!["core","updates","v3-zerotrust","qa"].includes(fixture)) throw Error("Unknown fixture");
const core = fixture === "core";
const source = read(core ? "tests/verify.luau" : "tests/verify-"+fixture+".luau");
const preamble = core ? read("tests/verify-components.luau").split('local SubUI = require("./dist/SubUI")')[0] : "";
const bundle = read("dist/SubUI.lua").replace("return __require(__getNode('src'))","return __require(__getNode('src')), __require");
const file = "tests/.fixture-"+process.pid+".luau";
const code = source.replace(/local SubUI = require\("\.{1,2}\/dist\/SubUI"\)/,()=>preamble+"\nlocal SubUI, fixtureRequire = (function()\n"+bundle+"\nend)()\n"+read("tests/fixture-roles.luau"));
if (code === source) throw Error("Fixture boundary missing");
fs.writeFileSync(file,code,{flag:"wx"});
try {
  const r=spawnSync(process.env.LUAU_BIN || "luau",[file],{stdio:"inherit"});
  if (r.error) throw r.error;
  process.exitCode=r.status??1;
} finally { fs.unlinkSync(file); }
