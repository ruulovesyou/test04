import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import {spawnSync} from "node:child_process";
import {fileURLToPath} from "node:url";

const TYPES = new Set(["Added", "Improved", "Fixed", "Breaking"]);
const SYNC_FILES = [
  "src/init.lua", "src/utility/security.lua", "tests/verify.luau",
  "tests/verify-v3-zerotrust.luau", "README.md", "Documentation.md",
  "example.lua", "updates.json", "liveupdate.md", "CHANGELOG.md",
];
const DIST_FILES = ["dist/SubUI.lua", "dist/Showcase.lua", "dist/manifest.json"];
const PROJECT_FILES = [
  "src", "tests", "docs", "dist", "release-manifests", "bundle.mjs",
  "module-graph.mjs", "promote.mjs", "release.mjs", "updates.json",
  "liveupdate.md", "README.md", "Documentation.md", "CHANGELOG.md",
  "example.lua", "API.md", "testingfeatures.lua", "testingfeatures_tabs_groups.lua",
];

const versionParts = value => {
  const match = /^(\d+)\.(\d+)$/.exec(value);
  if (!match) throw Error("Release versions must use major.minor form");
  return [Number(match[1]), Number(match[2])];
};

const nextVersion = value => {
  const [major, minor] = versionParts(value);
  return `${major}.${minor + 1}`;
};

const releaseValue = manifest => ({
  Version: manifest.Version,
  Date: manifest.Date,
  Summary: manifest.Summary,
  Changes: manifest.Changes.map(({Type, Scope, Title, Description}) => ({Type, Scope, Title, Description})),
});

const sameRelease = (left, right) => JSON.stringify(releaseValue(left)) === JSON.stringify(releaseValue(right));

export function validateManifest(manifest) {
  if (!manifest || typeof manifest !== "object" || Array.isArray(manifest)) throw Error("Release manifest must be an object");
  for (const field of ["Version", "BaseVersion", "Date", "Summary"]) {
    if (typeof manifest[field] !== "string" || !manifest[field].trim()) throw Error("Release manifest needs " + field);
  }
  versionParts(manifest.Version);
  versionParts(manifest.BaseVersion);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(manifest.Date) || Number.isNaN(Date.parse(manifest.Date))) throw Error("Release Date must be YYYY-MM-DD");
  if (!Array.isArray(manifest.Changes) || manifest.Changes.length === 0) throw Error("Release manifest needs categorized Changes");
  const seen = new Set();
  for (const change of manifest.Changes) {
    if (!change || !TYPES.has(change.Type)) throw Error("Change Type must be Added, Improved, Fixed or Breaking");
    for (const field of ["Scope", "Title", "Description"]) {
      if (typeof change[field] !== "string" || !change[field].trim()) throw Error("Release change needs " + field);
    }
    const key = `${change.Type}\0${change.Scope}\0${change.Title}`;
    if (seen.has(key)) throw Error("Duplicate release change: " + change.Title);
    seen.add(key);
  }
  return manifest;
}

export function planRelease(currentVersion, publishedVersion, releases, rawManifest) {
  const manifest = validateManifest(rawManifest);
  if (manifest.Version !== nextVersion(manifest.BaseVersion)) {
    throw Error("Release must use the next version after its BaseVersion");
  }
  if (!Array.isArray(releases)) throw Error("Existing release history must be an array");
  const existing = releases.filter(release => release.Version === manifest.Version);
  if (existing.length > 1) throw Error("Duplicate release version already exists: " + manifest.Version);
  if (existing.length === 1) {
    if (currentVersion !== manifest.Version || releases[0]?.Version !== manifest.Version || !sameRelease(existing[0], manifest)) {
      throw Error("Conflicting release already exists: " + manifest.Version);
    }
    return {mode: "retry", baseVersion: manifest.BaseVersion, version: manifest.Version};
  }
  if (manifest.BaseVersion !== currentVersion || publishedVersion !== currentVersion) {
    throw Error(`Release base ${manifest.BaseVersion} is not the current published base ${currentVersion} (origin/main: ${publishedVersion ?? "unavailable"})`);
  }
  if (manifest.Version !== nextVersion(currentVersion)) throw Error("Release must use the next version after " + currentVersion);
  if (releases[0]?.Version !== currentVersion) throw Error("Release feed Latest does not match the current source version");
  return {mode: "new", baseVersion: currentVersion, version: manifest.Version};
}

function renderLiveUpdate(manifest) {
  const lines = [
    `Version: ${manifest.Version}`,
    `Date: ${manifest.Date}`,
    `Title: SubUI V${manifest.Version} — ${manifest.Summary}`,
    "",
    "## Announcements",
    `- **SubUI V${manifest.Version}:** ${manifest.Summary}.`,
    "- **Updates Feed Live:** `updates.json` and `liveupdate.md` are synchronized by the release workflow.",
    "",
    "## Release Notes",
  ];
  for (const change of manifest.Changes) lines.push(`- **${change.Type} — ${change.Title} (${change.Scope}):** ${change.Description}`);
  return lines.join("\n") + "\n";
}

function renderChangelog(manifest, oldText) {
  const sections = new Map();
  for (const change of manifest.Changes) {
    if (!sections.has(change.Type)) sections.set(change.Type, []);
    sections.get(change.Type).push(`- **${change.Title} (${change.Scope}):** ${change.Description}`);
  }
  const lines = [`# SubUI V${manifest.Version}`, "", manifest.Summary, ""];
  for (const type of ["Added", "Improved", "Fixed", "Breaking"]) {
    const entries = sections.get(type);
    if (entries?.length) lines.push(`## ${type}`, "", ...entries, "");
  }
  const block = lines.join("\n").trimEnd() + "\n";
  const heading = `# SubUI V${manifest.Version}`;
  const at = oldText.indexOf(heading);
  if (at >= 0) {
    const rest = oldText.slice(at);
    const next = rest.slice(heading.length).search(/\n# /);
    const existing = next < 0 ? rest.trimEnd() + "\n" : rest.slice(0, heading.length + next).trimEnd() + "\n";
    if (existing !== block) throw Error("Changelog already contains conflicting release " + manifest.Version);
    return oldText;
  }
  return block + "\n" + oldText.replace(/^\s+/, "");
}

function setOne(text, pattern, replacement, file) {
  const result = text.replace(pattern, replacement);
  if (result === text) throw Error("Version marker missing in " + file);
  if (pattern.test(text) && pattern.global) throw Error("Version marker is ambiguous in " + file);
  return result;
}

export function createReleaseFiles(inputFiles, rawManifest, plan) {
  const manifest = validateManifest(rawManifest);
  const result = new Map();
  for (const file of SYNC_FILES) {
    if (typeof inputFiles[file] !== "string") throw Error("Missing release input " + file);
    result.set(file, inputFiles[file].replace(/\r\n?/g, "\n"));
  }
  const target = manifest.Version;
  const base = plan.mode === "new" ? manifest.BaseVersion : target;
  if (plan.mode === "new") {
    result.set("src/init.lua", setOne(result.get("src/init.lua"), new RegExp(`\\bVersion = "${base.replaceAll(".", "\\.")}"`), `Version = "${target}"`, "src/init.lua"));
    result.set("src/utility/security.lua", setOne(result.get("src/utility/security.lua"), new RegExp(`snap\\.subuiVersion = "${base.replaceAll(".", "\\.")}"`), `snap.subuiVersion = "${target}"`, "src/utility/security.lua"));
  } else {
    if (!result.get("src/init.lua").includes(`Version = "${target}"`)) throw Error("Version marker missing in src/init.lua");
    if (!result.get("src/utility/security.lua").includes(`snap.subuiVersion = "${target}"`)) throw Error("Version marker missing in src/utility/security.lua");
  }
  if (plan.mode === "new") {
    for (const file of ["tests/verify.luau", "tests/verify-v3-zerotrust.luau", "README.md", "Documentation.md", "example.lua"]) {
      const text = result.get(file);
      if (!text.includes(base)) throw Error("Version marker missing in " + file);
      result.set(file, text.replaceAll(base, target));
    }
  } else {
    for (const file of ["tests/verify.luau", "tests/verify-v3-zerotrust.luau", "README.md", "Documentation.md", "example.lua"]) {
      if (!result.get(file).includes(target)) throw Error("Version marker missing in " + file);
    }
  }
  const updates = JSON.parse(result.get("updates.json"));
  if (!Array.isArray(updates.Releases) || typeof updates.Latest !== "string") throw Error("Invalid updates.json shape");
  if (plan.mode === "new" && updates.Latest !== manifest.BaseVersion) throw Error("updates.json Latest does not match the published base version");
  const matches = updates.Releases.filter(release => release.Version === target);
  if (plan.mode === "new") {
    if (matches.length) throw Error("Release version already exists: " + target);
    updates.Releases.unshift(releaseValue(manifest));
  } else if (matches.length !== 1 || updates.Releases[0]?.Version !== target || !sameRelease(matches[0], manifest)) {
    throw Error("Existing release history does not match retry manifest");
  }
  updates.Latest = target;
  result.set("updates.json", JSON.stringify(updates, null, 2) + "\n");
  result.set("liveupdate.md", renderLiveUpdate(manifest));
  result.set("CHANGELOG.md", renderChangelog(manifest, result.get("CHANGELOG.md")));
  return result;
}

function sourceVersion(source, label) {
  const match = /\bVersion\s*=\s*"(\d+\.\d+)"/.exec(source);
  if (!match) throw Error("Could not read major.minor version from " + label);
  return match[1];
}

export function publishedReleaseState(root) {
  const source = spawnSync("git", ["show", "origin/main:src/init.lua"], {cwd: root, encoding: "utf8"});
  const feed = spawnSync("git", ["show", "origin/main:updates.json"], {cwd: root, encoding: "utf8"});
  if (source.error || source.status !== 0 || feed.error || feed.status !== 0) {
    throw Error("Cannot read origin/main version and feed; refresh origin/main before preparing a new release");
  }
  const version = sourceVersion(source.stdout, "origin/main:src/init.lua");
  const updates = JSON.parse(feed.stdout);
  if (updates.Latest !== version || updates.Releases?.[0]?.Version !== version) {
    throw Error("origin/main version and release feed do not agree");
  }
  return {version, updates};
}

function copyProject(root, stage) {
  for (const file of PROJECT_FILES) {
    const source = path.join(root, file);
    if (!fs.existsSync(source)) throw Error("Release input is missing: " + file);
    fs.cpSync(source, path.join(stage, file), {recursive: true, filter: entry => !fs.lstatSync(entry).isSymbolicLink()});
  }
}

function run(command, args, cwd, env) {
  const result = spawnSync(command, args, {cwd, env, stdio: "inherit"});
  if (result.error) throw result.error;
  if (result.status !== 0) throw Error(`${command} ${args.join(" ")} exited ${result.status}`);
}

function writeAtomically(root, files) {
  const previous = new Map();
  const temporary = [];
  const installed = [];
  try {
    for (const [file, contents] of files) {
      const dest = path.join(root, file);
      fs.mkdirSync(path.dirname(dest), {recursive: true});
      previous.set(dest, fs.existsSync(dest) ? fs.readFileSync(dest) : null);
      const temp = `${dest}.release-${process.pid}.tmp`;
      fs.writeFileSync(temp, contents, {flag: "wx"});
      temporary.push(temp);
    }
    for (let index = 0; index < files.size; index++) {
      const [file] = [...files][index];
      const dest = path.join(root, file);
      fs.renameSync(temporary[index], dest);
      installed.push(dest);
    }
  } catch (error) {
    for (const dest of installed.reverse()) {
      const bytes = previous.get(dest);
      if (bytes === null) fs.rmSync(dest, {force: true});
      else fs.writeFileSync(dest, bytes);
    }
    throw error;
  } finally {
    for (const temp of temporary) fs.rmSync(temp, {force: true});
  }
}

export function prepareRelease(root, manifestFile, options = {}) {
  const absoluteManifest = path.resolve(root, manifestFile);
  const manifestRelative = path.relative(root, absoluteManifest);
  if (path.isAbsolute(manifestRelative) || manifestRelative.startsWith(`..${path.sep}`)
    || manifestRelative !== "release-manifests" && !manifestRelative.startsWith(`release-manifests${path.sep}`)) {
    throw Error("Release manifests must be stored under release-manifests/");
  }
  const manifest = validateManifest(JSON.parse(fs.readFileSync(absoluteManifest, "utf8")));
  const src = fs.readFileSync(path.join(root, "src/init.lua"), "utf8");
  const currentVersion = sourceVersion(src, "src/init.lua");
  const updates = JSON.parse(fs.readFileSync(path.join(root, "updates.json"), "utf8"));
  const existing = updates.Releases.filter(release => release.Version === manifest.Version);
  const publishedVersion = existing.length ? null : (options.publishedVersion ?? publishedReleaseState(root).version);
  const plan = planRelease(currentVersion, publishedVersion, updates.Releases, manifest);
  const inputFiles = Object.fromEntries(SYNC_FILES.map(file => [file, fs.readFileSync(path.join(root, file), "utf8")]));
  const generated = createReleaseFiles(inputFiles, manifest, plan);
  const stage = fs.mkdtempSync(path.join(os.tmpdir(), "subui-release-"));
  try {
    copyProject(root, stage);
    for (const [file, contents] of generated) fs.writeFileSync(path.join(stage, file), contents);
    const env = {...process.env};
    env.SUBUI_RELEASE_SOURCE_ROOT = root;
    env.SUBUI_RELEASE_MANIFEST = path.join(stage, manifestRelative);
    if (!env.LUAU_BIN) {
      const localLuau = path.join(root, ".tools", "luau", "luau.exe");
      if (fs.existsSync(localLuau)) env.LUAU_BIN = localLuau;
    }
    const runCandidate = options.runCandidate ?? (candidate => {
      run(process.execPath, ["bundle.mjs", "--no-qa"], candidate, env);
      run(process.execPath, ["bundle.mjs", "--check"], candidate, env);
      run(process.execPath, ["tests/run-recovery.mjs", "window-interactions", "ui-performance", "layout", "geometry"], candidate, env);
      run(process.execPath, ["tests/run-fixture.mjs", "updates"], candidate, env);
      run(process.execPath, ["tests/verify-release-automation.mjs"], candidate, env);
    });
    runCandidate(stage);
    const outputs = new Map(generated);
    for (const file of DIST_FILES) outputs.set(file, fs.readFileSync(path.join(stage, file)));
    writeAtomically(root, outputs);
    return {mode: plan.mode, version: manifest.Version, fileCount: outputs.size};
  } finally {
    fs.rmSync(stage, {recursive: true, force: true});
  }
}

function main(args) {
  if (args.length !== 2 || args[0] !== "--manifest") {
    throw Error("Usage: node release.mjs --manifest release-manifests/v20.4.json");
  }
  const branch = spawnSync("git", ["branch", "--show-current"], {cwd: process.cwd(), encoding: "utf8"});
  if (branch.error || branch.status !== 0 || !branch.stdout.trim()) throw Error("Cannot verify release worktree branch");
  if (["main", "master"].includes(branch.stdout.trim())) throw Error("Prepare release candidates from an isolated worktree, not the primary branch");
  const result = prepareRelease(process.cwd(), args[1]);
  console.log(`Prepared SubUI V${result.version} (${result.mode}); ${result.fileCount} synchronized files. Not published.`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === path.resolve(fileURLToPath(import.meta.url))) {
  try { main(process.argv.slice(2)); }
  catch (error) { console.error(error.message); process.exitCode = 1; }
}
