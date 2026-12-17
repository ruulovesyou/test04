// Launch failures are environmental. A running suite's assertions still fail.
export function suiteStatus(result) {
  if (result.error) return "blocked";
  if (result.status === 0) return "passed";
  const output = (result.stdout || "") + "\n" + (result.stderr || "");
  if (/^BLOCKED:|\bspawn(?:Sync)?\b[^\n]*\b(?:ENOENT|EACCES|EPERM|ENOEXEC)\b/im.test(output)) return "blocked";
  return "failed";
}
