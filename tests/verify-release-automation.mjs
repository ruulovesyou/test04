import assert from "node:assert/strict";
import fs from "node:fs";
import {createReleaseFiles, planRelease, prepareRelease, publishedReleaseState} from "../release.mjs";

const previous = {
  Version: "20.3",
  Date: "2026-12-16",
  Summary: "Previous release",
  Changes: [{Type:"Fixed",Scope:"UI",Title:"Existing history",Description:"Must remain."}],
};
const manifest = {
  Version: "20.4",
  BaseVersion: "20.3",
  Date: "2026-12-18",
  Summary: "Stable UI scaling and synchronized release metadata",
  Changes: [
    {Type:"Added",Scope:"Build",Title:"Release metadata",Description:"Categorized and idempotent."},
    {Type:"Improved",Scope:"UI",Title:"Scale behavior",Description:"Preserves the window center."},
    {Type:"Fixed",Scope:"UI",Title:"Modal chrome",Description:"Removes redundant status controls."},
    {Type:"Breaking",Scope:"API",Title:"Explicit release manifests",Description:"Release batches require a manifest."},
  ],
};
const releases = [previous];

const actualFeed = JSON.parse(fs.readFileSync("updates.json","utf8"));
const actualManifestPath = process.env.SUBUI_RELEASE_MANIFEST || `release-manifests/v${actualFeed.Latest}.json`;
const actualManifest = JSON.parse(fs.readFileSync(actualManifestPath,"utf8"));
const actualVersion = actualManifest.Version;
assert.equal(actualFeed.Latest,actualVersion);
assert.equal(actualFeed.Releases.filter(release => release.Version===actualVersion).length,1);
assert(actualFeed.Releases.some(release => release.Version===actualManifest.BaseVersion),"previous feed history was removed");
assert.equal(/\bVersion = "([\d.]+)"/.exec(fs.readFileSync("src/init.lua","utf8"))?.[1],actualVersion);
for (const [file, marker] of [
  ["src/utility/security.lua",`snap.subuiVersion = "${actualVersion}"`],
  ["tests/verify.luau",`assertEq(SubUI.Version, "${actualVersion}"`],
  ["tests/verify-v3-zerotrust.luau",`assertEq(diag.subuiVersion, "${actualVersion}"`],
  ["README.md",`SubUI V${actualVersion}`], ["Documentation.md",`SubUI V${actualVersion}`],
  ["example.lua",`SubUI.Version == "${actualVersion}"`],
  ["liveupdate.md",`Version: ${actualVersion}\n`],
]) assert(fs.readFileSync(file,"utf8").includes(marker),`${file} version mismatch`);
const actualBuild = JSON.parse(fs.readFileSync("dist/manifest.json","utf8"));
assert.equal(actualBuild.version,actualVersion);
assert(fs.readFileSync("CHANGELOG.md","utf8").startsWith(`# SubUI V${actualVersion}`));
const publishedRoot = process.env.SUBUI_RELEASE_SOURCE_ROOT || process.cwd();
const published = publishedReleaseState(publishedRoot);
assert.equal(published.updates.Latest,published.version);
if (published.version === actualManifest.BaseVersion) {
  assert.equal(planRelease(actualManifest.BaseVersion,published.version,published.updates.Releases,actualManifest).mode,"new");
} else {
  assert.equal(published.version,actualManifest.Version,"candidate base is neither current nor published");
  assert.equal(planRelease(actualManifest.Version,published.version,published.updates.Releases,actualManifest).mode,"retry");
}

assert.equal(planRelease("20.3", "20.3", releases, manifest).mode, "new");
assert.throws(() => planRelease("20.3", "20.2", releases, manifest), /published base/);
assert.throws(() => planRelease("20.3", "20.3", releases, {...manifest,Version:"20.5"}), /next version/);

const files = {
  "src/init.lua": 'Version = "20.3",\n',
  "src/utility/security.lua": 'snap.subuiVersion = "20.3"\n',
  "tests/verify.luau": 'assertEq(SubUI.Version, "20.3")\n',
  "tests/verify-v3-zerotrust.luau": 'assertEq(diag.subuiVersion, "20.3")\n',
  "README.md": "# SubUI V20.3\nVersion-20.3\n",
  "Documentation.md": "# SubUI V20.3\n",
  "example.lua": 'assert(SubUI.Version == "20.3")\n',
  "updates.json": JSON.stringify({Latest:"20.3",Releases:releases},null,2)+"\n",
  "liveupdate.md": "Version: 20.3\nold release\n",
  "CHANGELOG.md": "# SubUI V20.3\n\nPrevious release body.\n\n# Unreleased\n\n## Pending\n\nKeep this section.\n",
};
const generated = createReleaseFiles(files, manifest, planRelease("20.3","20.3",releases,manifest));
const feed = JSON.parse(generated.get("updates.json"));
assert.equal(feed.Latest,"20.4");
assert.equal(feed.Releases.length,2);
assert.equal(feed.Releases[0].Version,manifest.Version);
assert.equal(feed.Releases[0].Date,manifest.Date);
assert.deepEqual(feed.Releases[0].Changes,manifest.Changes);
assert.equal("BaseVersion" in feed.Releases[0],false);
assert.equal(feed.Releases[1].Version,"20.3");
for (const type of ["Added","Improved","Fixed","Breaking"]) assert(generated.get("liveupdate.md").includes(`**${type} —`));
assert(generated.get("CHANGELOG.md").startsWith("# SubUI V20.4"));
assert(generated.get("CHANGELOG.md").includes("# SubUI V20.3\n\nPrevious release body."));
assert(generated.get("CHANGELOG.md").includes("# Unreleased\n\n## Pending\n\nKeep this section."));
assert(generated.get("README.md").includes("Version-20.4"));

const retry = planRelease("20.4","20.3",feed.Releases,manifest);
assert.equal(retry.mode,"retry");
assert.deepEqual(createReleaseFiles(Object.fromEntries(generated),manifest,retry),generated);
const conflicting = {...manifest,Changes:[...manifest.Changes,{Type:"Fixed",Scope:"UI",Title:"Different payload",Description:"Conflict."}]};
assert.throws(() => planRelease("20.4","20.3",feed.Releases,conflicting), /conflicting release/i);
assert.throws(() => planRelease("20.4","20.3",feed.Releases,{...manifest,Version:"20.5",BaseVersion:"20.4"}), /published base/);

const root = process.cwd();
const guarded = ["src/init.lua","src/utility/security.lua","updates.json","liveupdate.md","CHANGELOG.md",
  "README.md","Documentation.md","example.lua", "dist/SubUI.lua","dist/Showcase.lua","dist/manifest.json"];
const beforeFailure = new Map(guarded.map(file => [file,fs.readFileSync(file)]));
assert.throws(() => prepareRelease(root,actualManifestPath,{
  runCandidate: () => { throw Error("injected candidate failure"); },
}), /injected candidate failure/);
for (const [file, bytes] of beforeFailure) assert.deepEqual(fs.readFileSync(file),bytes,`failed candidate modified ${file}`);

console.log("Release sequencing, publication gate, categorized sync, history preservation and retry idempotence passed");
