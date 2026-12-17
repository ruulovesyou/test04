import { createHash } from "node:crypto";
import path from "node:path";

export const sha = text => createHash("sha256").update(text).digest("hex");

// Tokenize the static import subset. Skip comments and keep literals opaque.
function tokens(source) {
  const out = [];
  const token = /\s+|(?:--)?\[(=*)\[[\s\S]*?\]\1\]|--[^\n]*|"(?:\\[\s\S]|[^"\\])*"|'(?:\\[\s\S]|[^'\\])*'|`(?:\\[\s\S]|[^`\\])*`|\w+|./gy;
  for (const [value] of source.matchAll(token)) {
    if (/^\s|^--/.test(value)) continue;
    out.push(value);
  }
  return out;
}

// Accept the repository's static script paths and verify CLI fallback pairs.
export function validateGraph(modules) {
  const graph = new Map();
  const eager = new Map();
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
    const direct = new Set();
    eager.set(mod.id, direct);
    const parts = tokens(mod.source);
    const scopes = [];
    let primary;
    for (let i = 0; i < parts.length; i++) {
      const t = parts[i];
      // Luau expression-if has no closing end. Statement-if, do and function do.
      if (t === "function" || t === "do" || (t === "if" && !["=", "return", "(", ",", "then", "else", "{"].includes(parts[i-1]))) scopes.push(t);
      if (t === "end") scopes.pop();
      if (t === "local" && parts[i+2] === "=" && parts[i+3] === "script") {
        let end = i+4;
        while (parts[end] === ".") end += 2;
        aliases.set(parts[i+1], resolve(parts.slice(i+3,end).join("")));
      }
      if (t !== "require" || parts[i-1] === "." || parts[i-1] === ":") continue;
      const close = parts.indexOf(")", i+2);
      if (parts[i+1] !== "(" || close < 0) throw Error("Unsupported require in " + mod.id);
      const target = parts.slice(i+2,close).join("");
      const fallback = target.match(/^["'](\.\.?\/[\w./]+)["']$/);
      if (fallback) {
        const dir = mod.init ? mod.id : path.posix.dirname(mod.id);
        if (parts[i-1] !== "else" || primary?.close !== i-2 || path.posix.join(dir, fallback[1]) !== primary.id) {
          throw Error("Unsupported or mismatched CLI fallback in " + mod.id + ": " + target);
        }
      } else {
        const id = resolve(target);
        if (!graph.has(id)) throw Error("Missing " + id + " from " + mod.id);
        refs.add(id);
        if (!scopes.includes("function")) direct.add(id);
        primary = {id, close};
      }
      i = close;
    }
    mod.requires = [...refs].sort();
  }
  const visiting = new Set(), done = new Set();
  function checkEager(id) {
    if (visiting.has(id)) throw Error("Eager require cycle: " + [...visiting,id].join(" -> "));
    if (done.has(id)) return;
    visiting.add(id);
    eager.get(id).forEach(checkEager);
    visiting.delete(id);
    done.add(id);
  }
  for (const id of graph.keys()) checkEager(id);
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
