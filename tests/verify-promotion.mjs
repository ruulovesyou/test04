import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { promote } from "../promote.mjs";
import { sha } from "../module-graph.mjs";

const root = fs.mkdtempSync(path.join(os.tmpdir(), "subui-promote-"));
const live = path.join(root, "dist");
const backup = path.join(root, ".subui-previous-dist");
const outputs = value => new Map([
  ["SubUI.lua", value], ["Showcase.lua", value],
  ["manifest.json", JSON.stringify({bundleSha256:sha(value), showcaseSha256:sha(value)})],
]);
const verify = value => {
  for (const [file, data] of outputs(value)) assert.equal(fs.readFileSync(path.join(live,file),"utf8"),data);
  assert(!fs.existsSync(backup));
  assert(!fs.existsSync(path.join(root,".subui-build.lock")));
};
try {
  promote(root, outputs("old"), true);
  for (const item of ["src","tests","docs"]) fs.mkdirSync(path.join(root,item));
  for (const name of ["bundle.mjs","module-graph.mjs","promote.mjs","example.lua","testingfeatures.lua",
    "testingfeatures_tabs_groups.lua","updates.json","liveupdate.md","README.md","Documentation.md","API.md"])
    fs.writeFileSync(path.join(root,name),"");
  const qa = path.join(root,"tests","run-qa.mjs");
  fs.writeFileSync(qa,"process.exit(9)");
  assert.throws(()=>promote(root,outputs("bad"),false),/QA exit 9/);
  verify("old");
  fs.renameSync(live,backup);
  assert.throws(()=>promote(root,outputs("bad"),false),/QA exit 9/);
  verify("old");
  fs.cpSync(live,backup,{recursive:true});
  fs.writeFileSync(qa,"import fs from 'node:fs'; fs.writeFileSync('dist/SubUI.lua','changed')");
  assert.throws(()=>promote(root,outputs("bad"),false),/changed during QA/);
  verify("old");
  const rename = fs.renameSync;
  try {
    fs.renameSync = (from,to) => {
      if (to === live && from !== backup) throw Error("swap failure");
      return rename(from,to);
    };
    assert.throws(()=>promote(root,outputs("new"),true),/swap failure/);
  } finally { fs.renameSync = rename; }
  verify("old");
  fs.writeFileSync(qa,"");
  promote(root,outputs("new"),false);
  verify("new");
  console.log("QA rejection, interruption recovery, integrity, rollback and promotion passed");
} finally { fs.rmSync(root,{recursive:true,force:true}); }
