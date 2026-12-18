import { sha } from "./module-graph.mjs";
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";

const artifacts = ["SubUI.lua", "Showcase.lua", "manifest.json"];
const reports = ["QA_REPORT.json", "QA_REPORT.md"];

function checkDirectory(dir) {
  if (fs.lstatSync(dir).isSymbolicLink() || fs.readdirSync(dir).some(name =>
    !artifacts.includes(name) || !fs.lstatSync(path.join(dir, name)).isFile())) {
    throw Error("Unexpected files or links in " + dir);
  }
}

function discard(dir) {
  checkDirectory(dir);
  for (const file of fs.readdirSync(dir)) fs.unlinkSync(path.join(dir, file));
  fs.rmdirSync(dir);
}

export function promote(root, outputs, skipQA) {
  const live = path.join(root, "dist");
  const backup = path.join(root, ".subui-previous-dist");
  const lock = path.join(root, ".subui-build.lock");
  if (fs.existsSync(lock)) {
    const pid = Number(fs.readFileSync(lock, "utf8"));
    if (!Number.isSafeInteger(pid) || pid < 1) throw Error("Check build lock " + lock);
    try { process.kill(pid, 0); throw Error("Build already running"); }
    catch (error) {
      if (error.code !== "ESRCH") throw error;
      fs.unlinkSync(lock);
    }
  }
  fs.writeFileSync(lock, String(process.pid), {flag:"wx"});
  let stage;
  try {
    if (fs.existsSync(backup)) {
      checkDirectory(backup);
      if (!fs.existsSync(live)) fs.renameSync(backup, live);
      else {
        checkDirectory(live);
        const manifest = JSON.parse(fs.readFileSync(path.join(live,"manifest.json"), "utf8"));
        for (const [name, key] of [["SubUI.lua","bundleSha256"],["Showcase.lua","showcaseSha256"]]) {
          if (sha(fs.readFileSync(path.join(live,name))) !== manifest[key]) throw Error("Interrupted distribution needs inspection");
        }
        discard(backup);
      }
    }
    if (fs.existsSync(live)) checkDirectory(live);
    stage = fs.mkdtempSync(path.join(root, ".subui-candidate-"));
    const candidate = path.join(stage, "dist");
    fs.mkdirSync(candidate);
    for (const [file, data] of outputs) fs.writeFileSync(path.join(candidate,path.basename(file)),data,{flag:"wx"});
    if (!skipQA) {
      for (const item of ["src","tests","docs","bundle.mjs","module-graph.mjs","promote.mjs","example.lua",
        "testingfeatures.lua","testingfeatures_tabs_groups.lua","updates.json","liveupdate.md","README.md","Documentation.md","API.md"]) {
        fs.cpSync(path.join(root,item), path.join(stage,item), {recursive:true,filter: file => !fs.lstatSync(file).isSymbolicLink()});
      }
      const result = spawnSync(process.execPath, ["tests/run-qa.mjs"], {cwd:stage,stdio:"inherit",
        env:{...process.env, PATH:path.join(root,".tools","luau")+path.delimiter+process.env.PATH}});
      for (const file of reports) {
        if (fs.existsSync(path.join(stage,file))) fs.copyFileSync(path.join(stage,file),path.join(root,file));
      }
      if (result.error || result.status !== 0) throw result.error || Error("Candidate QA exit " + result.status);
    }
    checkDirectory(candidate);
    for (const [file, data] of outputs) {
      if (!fs.readFileSync(path.join(candidate,path.basename(file))).equals(Buffer.from(data))) throw Error("Candidate changed during QA");
    }
    if (fs.existsSync(live)) fs.renameSync(live, backup);
    try { fs.renameSync(candidate,live); }
    catch (error) {
      if (!fs.existsSync(live) && fs.existsSync(backup)) fs.renameSync(backup,live);
      throw error;
    }
    if (fs.existsSync(backup)) discard(backup);
  } finally {
    try { if (stage) fs.rmSync(stage,{recursive:true,force:true}); }
    finally { fs.unlinkSync(lock); }
  }
}
