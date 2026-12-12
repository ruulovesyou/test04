import assert from "node:assert/strict";
import { validateGraph } from "../module-graph.mjs";

const entry = {id: "src", source: "return require(script.child)"};
const child = {id: "src/child", source: "return 42"};
assert.deepEqual(validateGraph([entry, child])[0].requires, ["src/child"]);
assert.throws(() => validateGraph([entry, child, child]), /Duplicate/);
assert.throws(() => validateGraph([entry]), /Missing/);
assert.throws(() => validateGraph([{...entry,source:"return require(script.Other)"},child]), /Missing/);
assert.throws(() => validateGraph([{...entry,source:'return require("outside")'}]), /Unsupported/);
assert.throws(() => validateGraph([{...entry,source:"return 1"},child]), /Unreachable/);
assert.throws(() => validateGraph([{...entry,source:"return require(getModule())"}]), /Unsupported/);
console.log("Dependency graph checks passed (7/7)");
