import { createHash } from "node:crypto";
import path from "node:path";

export const sha = text => createHash("sha256").update(text).digest("hex");

// Accept the repository's static script paths and verify CLI fallback pairs.
export function validateGraph(modules) {
  const graph = new Map();
  const ids = new Set();
  for (const mod of modules) {
    if (ids.has(mod.id.toLowerCase())) throw Error("Duplicate module: " + mod.id);
    ids.add(mod.id.toLowerCase());
    graph.set(mod.id, mod);
  }
  for (const mod of modules) {
    const refs = new Set();
    const aliases = new Map([["script", mod.id]]);
    const resolve = expr => {
      const [base, ...parts] = expr.split(".");
      let id = aliases.get(base);
      if (!id || !/^\w+(\.\w+)*$/.test(expr)) throw Error("Unsupported require in " + mod.id + ": " + expr);
      for (const part of parts) id = part === "Parent" ? path.posix.dirname(id) : id + "/" + part;
      return id;
    };
    for (const raw of mod.source.split("\n")) {
      const line = raw.trim();
      if (line.startsWith("--")) continue;
      const alias = line.match(/^local (\w+) = (script(?:\.\w+)+)$/);
      if (alias) aliases.set(alias[1], resolve(alias[2]));
      let primary;
      for (const [, target] of line.matchAll(/\brequire\s*\(([^)]*)\)/g)) {
        const fallback = target.match(/^"(\.\.?\/[\w./]+)"$/);
        if (fallback) {
          const dir = mod.init ? mod.id : path.posix.dirname(mod.id);
          if (!primary || path.posix.join(dir, fallback[1]) !== primary) {
            throw Error("Unsupported or mismatched CLI fallback in " + mod.id + ": " + target);
          }
          continue;
        }
        primary = resolve(target);
        if (!graph.has(primary)) throw Error("Missing " + primary + " from " + mod.id);
        refs.add(primary);
      }
    }
    mod.requires = [...refs].sort();
  }
  const seen = new Set();
  function visit(id) {
    if (seen.has(id)) return;
    seen.add(id);
    if (!graph.has(id)) throw Error("Missing " + id);
    graph.get(id).requires.forEach(visit);
  }
  visit("src");
  for (const id of graph.keys()) if (!seen.has(id)) throw Error("Unreachable " + id);
  return modules;
}
