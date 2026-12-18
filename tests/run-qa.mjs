// tests/run-qa.mjs
// Unified Automated QA & Issue Detection Runner for SubUI V20.0.
// Orchestrates static analysis, existing test/bench suites, and deep Luau QA probes,
// then generates deduplicated QA_REPORT.json and QA_REPORT.md.

import { suiteStatus } from "./suite-status.mjs";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const __filename = fileURLToPath(import.meta.url);
const rootDir = path.resolve(path.dirname(__filename), "..");
const srcDir = path.join(rootDir, "src");
const bundlePath = path.join(rootDir, "dist", "SubUI.lua");
const qaLuauPath = path.join(rootDir, "tests", "verify-qa.luau");
const reportJsonPath = path.join(rootDir, "QA_REPORT.json");
const reportMdPath = path.join(rootDir, "QA_REPORT.md");

const defaultLuau = [
    path.resolve(process.cwd(), ".tools/luau/luau.exe"),
    path.resolve(process.cwd(), ".tools/luau/luau"),
].find((p) => fs.existsSync(p)) || "luau";
const luauBin = process.env.LUAU_BIN || (fs.existsSync(defaultLuau) ? defaultLuau : "luau");

const version = JSON.parse(fs.readFileSync(path.join(rootDir, "dist/manifest.json"), "utf8")).version;
const checks = [];
const rawFindings = [];
const benchmarks = {};

function addCheck(name, category, status, details = "", durationMs = 0) {
  checks.push({ name, category, status, details, durationMs: Math.round(durationMs) });
}

function addFinding(f) {
  rawFindings.push({
    category: f.category || "general",
    severity: f.severity || "medium",
    classification: f.classification || "suspected_issue",
    component: f.component || "SubUI",
    file: (f.file || "unknown").replace(/\\/g, "/"),
    line: Number.isFinite(f.line) ? f.line : 1,
    summary: f.summary || "Unspecified issue",
    reproductionSteps: Array.isArray(f.reproductionSteps) ? f.reproductionSteps : [String(f.reproductionSteps || "Run node tests/run-qa.mjs")],
    expected: f.expected || "",
    actual: f.actual || "",
    evidence: f.evidence || "",
    recommendedFix: f.recommendedFix || "",
    confidence: f.confidence || "medium",
  });
}

function walkLuaFiles(dir) {
  const results = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkLuaFiles(full));
    } else if (entry.isFile() && (entry.name.endsWith(".lua") || entry.name.endsWith(".luau"))) {
      results.push(full);
    }
  }
  return results.sort();
}

// ============================================================================
// 1. AUTOMATED STATIC ANALYSIS
// ============================================================================
function runStaticAnalysis() {
  const t0 = performance.now();
  const files = walkLuaFiles(srcDir);
  let staticDefects = 0;

  const parity = spawnSync(process.execPath, ["bundle.mjs", "--check"], {cwd: rootDir, encoding: "utf8"});
  if (parity.status !== 0) {
    staticDefects++;
    addFinding({
      category: "static_analysis", severity: "critical", classification: "confirmed_defect",
      component: "Build/Bundle", file: "dist/SubUI.lua", line: 1, summary: "Bundle parity failed",
      reproductionSteps: ["node bundle.mjs --check"], expected: "Exact source and manifest parity",
      actual: "Invalid build", evidence: parity.stderr || String(parity.error),
      recommendedFix: "Resolve module errors and rebuild with node bundle.mjs", confidence: "high",
    });
  }

  for (const fullPath of files) {
    const relPath = path.relative(rootDir, fullPath).replace(/\\/g, "/");
    const compName = path.basename(fullPath, path.extname(fullPath));
    const text = fs.readFileSync(fullPath, "utf8");
    const lines = text.split(/\r?\n/);

    // Check --!strict header
    if (!lines[0] || !lines[0].trim().startsWith("--!strict")) {
      addFinding({
        category: "static_analysis",
        severity: "low",
        classification: "suspected_issue",
        component: compName,
        file: relPath,
        line: 1,
        summary: "Missing --!strict Luau typechecking directive",
        reproductionSteps: ["Inspect line 1 of " + relPath],
        expected: "--!strict on line 1",
        actual: (lines[0] || "").trim() || "<empty>",
        evidence: "First line does not start with --!strict",
        recommendedFix: "Add --!strict to line 1 of " + relPath,
        confidence: "high",
      });
    }

    // Check file maintainability ceiling (>800 lines, excluding icons.lua lookup table)
    if (lines.length > 800 && relPath !== "src/utility/icons.lua") {
      addFinding({
        category: "maintainability",
        severity: "info",
        classification: "informational",
        component: compName,
        file: relPath,
        line: 1,
        summary: `Large module (${lines.length} lines exceeds 800-line maintainability guideline)`,
        reproductionSteps: ["Count lines in " + relPath],
        expected: "<= 800 lines per focused module (advisory)",
        actual: `${lines.length} lines`,
        evidence: `${relPath} has ${lines.length} lines`,
        recommendedFix: "Consider splitting cohesive helpers into dedicated utility submodules when refactoring",
        confidence: "low",
      });
    }

    for (let i = 0; i < lines.length; i++) {
      const ln = lines[i];
      const trimmed = ln.trim();
      if (trimmed.startsWith("--")) continue;
      const lineNo = i + 1;

      // Raw game:GetService outside security.lua
      if (relPath !== "src/utility/security.lua" && /\bgame:GetService\s*\(/.test(ln)) {
        staticDefects++;
        addFinding({
          category: "static_analysis",
          severity: "medium",
          classification: "confirmed_defect",
          component: compName,
          file: relPath,
          line: lineNo,
          summary: "Direct game:GetService() bypasses SecureMode cloneref wrapper",
          reproductionSteps: [`Inspect ${relPath}:${lineNo}`],
          expected: "Service accessed via security.getService() or runtime.<Service>",
          actual: trimmed,
          evidence: `${relPath}:${lineNo}: ${trimmed}`,
          recommendedFix: "Use security.getService(...) or runtime.<Service> instead of raw game:GetService(...)",
          confidence: "high",
        });
      }

      // Disallowed hidden-property manipulation or executor-specific hooks
      if (/\b(gethiddenproperty|sethiddenproperty|hookmetamethod|hookfunction|newcclosure)\b/.test(ln)) {
        staticDefects++;
        addFinding({
          category: "static_analysis",
          severity: "high",
          classification: "confirmed_defect",
          component: compName,
          file: relPath,
          line: lineNo,
          summary: "Disallowed hidden-property or hook manipulation API detected",
          reproductionSteps: [`Inspect ${relPath}:${lineNo}`],
          expected: "Zero hidden-property or hook-manipulation calls in executor-agnostic SecureMode V2",
          actual: trimmed,
          evidence: `${relPath}:${lineNo}: ${trimmed}`,
          recommendedFix: "Remove hidden-property/hook manipulation and use standard Luau APIs",
          confidence: "high",
        });
      }

      // Unguarded print/warn outside runtime.lua and signal.lua
      if (relPath !== "src/utility/runtime.lua" && relPath !== "src/utility/signal.lua") {
        if (/(^|[^.\w:])(print|warn)\s*\(/.test(ln)) {
          addFinding({
            category: "static_analysis",
            severity: "low",
            classification: "suspected_issue",
            component: compName,
            file: relPath,
            line: lineNo,
            summary: "Direct print/warn call may leak LogService fingerprint under SecureMode",
            reproductionSteps: [`Inspect ${relPath}:${lineNo}`],
            expected: "Routine logs routed through runtime.warn / runtime.log",
            actual: trimmed,
            evidence: `${relPath}:${lineNo}: ${trimmed}`,
            recommendedFix: "Replace direct warn/print with runtime.warn / runtime.log",
            confidence: "medium",
          });
        }
      }

      // Hardcoded external asset URLs outside security.lua & icons.lua
      if (relPath !== "src/utility/security.lua" && relPath !== "src/utility/icons.lua") {
        if (/(rbxassetid:\/\/|rbxthumb:\/\/)/i.test(ln)) {
          addFinding({
            category: "static_analysis",
            severity: "medium",
            classification: "suspected_issue",
            component: compName,
            file: relPath,
            line: lineNo,
            summary: "Hardcoded Roblox asset URI outside icons/security modules",
            reproductionSteps: [`Inspect ${relPath}:${lineNo}`],
            expected: "Zero hardcoded external asset IDs in UI components",
            actual: trimmed,
            evidence: `${relPath}:${lineNo}: ${trimmed}`,
            recommendedFix: "Use pure-code icons/shapes or route through icons.lua ZeroAsset fallback",
            confidence: "medium",
          });
        }
      }
    }
  }

  addCheck(
    `Static Analysis (${files.length} Luau modules)`,
    "static_analysis",
    staticDefects === 0 ? "passed" : "failed",
    `Scanned ${files.length} files, confirmed defects=${staticDefects}`,
    performance.now() - t0
  );
}

// ============================================================================
// 2. RUN EXISTING TEST & BENCHMARK SUITES
// ============================================================================
function runSubprocessSuite({ name, category, cmd, args, file }) {
  const t0 = performance.now();
  const res = spawnSync(cmd, args, { cwd: rootDir, encoding: "utf8" });
  const elapsed = performance.now() - t0;
  const combined = ((res.stdout || "") + "\n" + (res.stderr || "")).trim();
  const status = suiteStatus(res);
  const ok = status === "passed";

  if (status === "failed") {
    const firstErrLine = combined.split(/\r?\n/).find((l) => /error|fail|assert|exception/i.test(l)) || combined.slice(0, 240);
    addFinding({
      category,
      severity: "critical",
      classification: "confirmed_defect",
      component: name,
      file,
      line: 1,
      summary: `Suite failed: ${name}`,
      reproductionSteps: [`Run: ${cmd} ${args.join(" ")}`],
      expected: "Exit code 0 with all assertions passing",
      actual: `Exit code ${res.status ?? "error"}: ${firstErrLine}`,
      evidence: combined.slice(-600),
      recommendedFix: `Investigate failing assertion in ${file}`,
      confidence: "high",
    });
  }

  addCheck(name, category, status, `${path.basename(cmd)} ${args.map(a=>a.replace(rootDir+path.sep,"")).join(" ")} (exit ${res.status})`, elapsed);
  return { ok, output: combined };
}

function parseBenchmarks(output) {
  const regex = /^\[(Protected)\]\s+init=([\d.]+)ms\(p95=([\d.]+)ms\)\s+\|\s+100ctrl=([\d.]+)ms\(p95=([\d.]+)ms\)\s+\|\s+6themes=([\d.]+)ms\s+\|\s+100dyn=([\d.]+)ms\s+\|\s+destroy=([\d.]+)ms\(p95=([\d.]+)ms\)\s+\|\s+50cycMemDelta=([-\d.]+)KB/gm;
  let match;
  while ((match = regex.exec(output)) !== null) {
    const [, profile, initMs, initP95, ctrlMs, ctrlP95, themesMs, dynMs, destroyMs, destroyP95, memDeltaKB] = match;
    benchmarks[profile] = {
      initMs: Number(initMs),
      initP95Ms: Number(initP95),
      ctrl100Ms: Number(ctrlMs),
      ctrl100P95Ms: Number(ctrlP95),
      themes6Ms: Number(themesMs),
      dyn100Ms: Number(dynMs),
      destroyMs: Number(destroyMs),
      destroyP95Ms: Number(destroyP95),
      memDelta50CycKB: Number(memDeltaKB),
    };
    // Flag significant performance or memory regressions
    if (Number(memDeltaKB) > 256) {
      addFinding({
        category: "performance_benchmarking",
        severity: "medium",
        classification: "suspected_issue",
        component: `Benchmark/${profile}`,
        file: "tests/bench-security.luau",
        line: 1,
        summary: `50-cycle memory delta elevated under ${profile} (+${memDeltaKB} KB)`,
        reproductionSteps: ["Run node tests/run-bench.mjs"],
        expected: "50cycMemDelta <= 256 KB",
        actual: `${memDeltaKB} KB`,
        evidence: match[0],
        recommendedFix: "Audit retained references in window/component disposal path",
        confidence: "medium",
      });
    }
  }
}

// ============================================================================
// 3. RUN DEEP QA LUAU PROBE (tests/verify-qa.luau)
// ============================================================================
function runQaProbe() {
  const t0 = performance.now();
  if (!fs.existsSync(bundlePath) || !fs.existsSync(qaLuauPath)) {
    addCheck("Deep QA Probe (verify-qa.luau)", "interaction_testing", "unverified", "Missing bundle or verify-qa.luau", 0);
    return;
  }
  const bundleSource = fs.readFileSync(bundlePath, "utf8");
  const probeSource = fs.readFileSync(qaLuauPath, "utf8");
  const needle = 'local SubUI = require("./dist/SubUI")';
  const combined = probeSource.replace(needle, () => `local SubUI = (function()\n${bundleSource}\nend)()`);
  const tmpFile = path.join(os.tmpdir(), `subui-qa-${process.pid}-${Date.now()}.luau`);
  fs.writeFileSync(tmpFile, combined, "utf8");

  let res;
  try {
    res = spawnSync(luauBin, [tmpFile], { cwd: rootDir, encoding: "utf8" });
  } finally {
    try { fs.unlinkSync(tmpFile); } catch {}
  }

  const elapsed = performance.now() - t0;
  const out = ((res.stdout || "") + "\n" + (res.stderr || "")).trim();
  const jsonLine = out.split(/\r?\n/).find((l) => l.startsWith("QA_PROBE_JSON:"));

  if (suiteStatus(res) === "blocked") {
    addCheck("Deep QA Probe", "interaction_testing", "blocked", res.error?.code || "Luau unavailable", elapsed);
    return;
  }
  if (res.status !== 0 || !jsonLine) {
    addFinding({
      category: "interaction_testing",
      severity: "critical",
      classification: "confirmed_defect",
      component: "QAProbe",
      file: "tests/verify-qa.luau",
      line: 1,
      summary: "Deep QA probe crashed before emitting structured results",
      reproductionSteps: ["Run node tests/run-qa.mjs"],
      expected: "QA_PROBE_JSON output with exit code 0",
      actual: `Exit ${res.status ?? "error"}`,
      evidence: out.slice(-600),
      recommendedFix: "Inspect Luau stacktrace in tests/verify-qa.luau output",
      confidence: "high",
    });
    addCheck("Deep QA Probe (verify-qa.luau)", "interaction_testing", "failed", "Probe crashed", elapsed);
    return;
  }

  const payload = JSON.parse(jsonLine.slice("QA_PROBE_JSON:".length));
  for (const c of payload.checks || []) {
    addCheck(c.name, c.category, c.status, c.details, elapsed / Math.max(1, (payload.checks || []).length));
  }
  for (const f of payload.findings || []) {
    addFinding(f);
  }
  if (payload.metrics) {
    benchmarks.qaStress = payload.metrics;
  }
}

// ============================================================================
// 4. DEDUPLICATION & REPORT GENERATION
// ============================================================================
function deduplicateFindings(list) {
  const seen = new Map();
  const severityRank = { critical: 0, high: 1, medium: 2, low: 3, info: 4 };

  for (const item of list) {
    const key = `${item.category}|${item.file}|${item.line}|${item.summary.toLowerCase().trim()}`;
    if (!seen.has(key)) {
      seen.set(key, { ...item, occurrences: 1 });
    } else {
      const prev = seen.get(key);
      prev.occurrences += 1;
      if (item.evidence && !prev.evidence.includes(item.evidence)) {
        prev.evidence = `${prev.evidence}; ${item.evidence}`.slice(0, 600);
      }
    }
  }

  const classRank = { confirmed_defect: 0, suspected_issue: 1, informational: 2 };
  const deduped = Array.from(seen.values()).sort((a, b) => {
    const clsDiff = (classRank[a.classification] ?? 9) - (classRank[b.classification] ?? 9);
    if (clsDiff !== 0) return clsDiff;
    const sevDiff = (severityRank[a.severity] ?? 9) - (severityRank[b.severity] ?? 9);
    if (sevDiff !== 0) return sevDiff;
    return a.file.localeCompare(b.file) || a.line - b.line;
  });

  return deduped.map((item, idx) => ({
    id: `QA-${String(idx + 1).padStart(3, "0")}`,
    ...item,
  }));
}

function generateReports(issues) {
  const unverifiedChecks = [
    {name: "Live graphical rendering and native input", category: "visual_regression", status: "unverified",
     details: "Requires a graphical Roblox client. Mock input is scoped to the headless harness."},
    {
      name: "Live Roblox Client GPU Pixel-Diff Visual Regression",
      category: "visual_regression",
      status: "unverified",
      details: "Headless Luau runtime cannot rasterize pixels or capture GPU framebuffers; only palette tokens, contrast ratios, and layout invariants were verified.",
    },
    {
      name: "Third-Party Executor Hook Parity (Live Runtime)",
      category: "security_runtime",
      status: "unverified",
      details: "Headless tests validate capability negotiation with mocks; live executor-specific gethui/protect_gui/cloneref behavior requires in-client execution.",
    },
    {
      name: "Hardware DPI & Native TopBar GuiInset Scaling",
      category: "layout_validation",
      status: "unverified",
      details: "Multi-viewport bounds were verified with mocked Camera.ViewportSize and GuiService:GetGuiInset(); physical high-DPI displays require live client testing.",
    },
  ];
  for (const u of unverifiedChecks) {
    addCheck(u.name, u.category, u.status, u.details, 0);
  }

  const confirmedDefects = issues.filter((i) => i.classification === "confirmed_defect");
  const suspectedIssues = issues.filter((i) => i.classification === "suspected_issue");
  const informationalObservations = issues.filter((i) => i.classification === "informational");
  const passedCount = checks.filter((c) => c.status === "passed").length;
  const blockedCount = checks.filter((c) => c.status === "blocked").length;
  const failedCount = checks.filter((c) => c.status === "failed").length;
  const unverifiedCount = checks.filter((c) => c.status === "unverified").length;

  const report = {
    generatedAt: new Date().toISOString(),
    project: `SubUI V${version}`,
    environment: {
      node: process.version,
      platform: process.platform,
      luauBin,
    },
    summary: {
      totalChecks: checks.length,
      passed: passedCount,
      failed: failedCount,
      blocked: blockedCount,
      unverified: unverifiedCount,
      totalIssues: confirmedDefects.length + suspectedIssues.length,
      confirmedDefects: confirmedDefects.length,
      suspectedIssues: suspectedIssues.length,
      informationalObservations: informationalObservations.length,
    },
    checks,
    benchmarks,
    issues,
  };

  fs.writeFileSync(reportJsonPath, JSON.stringify(report, null, 2) + "\n", "utf8");

  const md = [];
  md.push(`# SubUI V${version} Automated QA Report`);
  md.push("");
  md.push(`- **Generated At (UTC):** ${report.generatedAt}`);
  md.push(`- **Runtime:** Node ${process.version} (${process.platform}) + Headless Luau`);
  md.push(`- **Checks:** ${passedCount} passed | ${failedCount} failed | ${blockedCount} blocked | ${unverifiedCount} unverified (total ${checks.length})`);
  md.push(`- **Findings:** ${confirmedDefects.length} confirmed defect(s) | ${suspectedIssues.length} suspected issue(s) | ${informationalObservations.length} informational observation(s)`);
  md.push("");

  md.push("## Check Matrix");
  md.push("");
  md.push("| Check | Category | Status | Details |");
  md.push("| :--- | :--- | :--- | :--- |");
  for (const c of checks) {
    const badge = c.status.toUpperCase();
    md.push(`| ${c.name} | \`${c.category}\` | **${badge}** | ${c.details.replace(/\|/g, "\\|")} |`);
  }
  md.push("");

  if (Object.keys(benchmarks).length > 0) {
    md.push("## Performance Benchmarks");
    md.push("");
    md.push("| Profile | Init (ms) | Init p95 (ms) | 100 Controls (ms) | 6 Themes (ms) | Destroy (ms) | 50-Cycle Heap Delta (KB) |");
    md.push("| :--- | ---: | ---: | ---: | ---: | ---: | ---: |");
    for (const p of ["Protected"]) {
      const b = benchmarks[p];
      if (b) {
        md.push(`| ${p} | ${b.initMs} | ${b.initP95Ms} | ${b.ctrl100Ms} | ${b.themes6Ms} | ${b.destroyMs} | ${b.memDelta50CycKB} |`);
      }
    }
    if (benchmarks.qaStress) {
      md.push("");
      md.push(`- **60-Cycle + 200-Control Stress:** ${benchmarks.qaStress.stress60CyclesAnd200CtrlMs} ms | **Heap Delta:** ${benchmarks.qaStress.stressHeapDeltaKB} KB`);
    }
    md.push("");
  }

  md.push("## Confirmed Defects");
  md.push("");
  if (confirmedDefects.length === 0) {
    md.push("_None detected._");
    md.push("");
  } else {
    for (const iss of confirmedDefects) {
      md.push(`### ${iss.id} [${iss.severity.toUpperCase()}] ${iss.summary}`);
      md.push(`- **Classification:** Confirmed Defect`);
      md.push(`- **Component / Location:** \`${iss.component}\` — \`${iss.file}:${iss.line}\``);
      md.push(`- **Confidence:** ${iss.confidence}`);
      md.push(`- **Reproduction Steps:** ${iss.reproductionSteps.join(" -> ")}`);
      md.push(`- **Expected:** ${iss.expected}`);
      md.push(`- **Actual:** ${iss.actual}`);
      md.push(`- **Evidence:** \`${iss.evidence}\``);
      md.push(`- **Recommended Fix:** ${iss.recommendedFix}`);
      md.push("");
    }
  }

  md.push("## Suspected Issues");
  md.push("");
  if (suspectedIssues.length === 0) {
    md.push("_None detected._");
    md.push("");
  } else {
    for (const iss of suspectedIssues) {
      md.push(`### ${iss.id} [${iss.severity.toUpperCase()}] ${iss.summary}`);
      md.push(`- **Classification:** Suspected Issue (occurrences: ${iss.occurrences})`);
      md.push(`- **Component / Location:** \`${iss.component}\` — \`${iss.file}:${iss.line}\``);
      md.push(`- **Confidence:** ${iss.confidence}`);
      md.push(`- **Reproduction Steps:** ${iss.reproductionSteps.join(" -> ")}`);
      md.push(`- **Expected:** ${iss.expected}`);
      md.push(`- **Actual:** ${iss.actual}`);
      md.push(`- **Evidence:** \`${iss.evidence}\``);
      md.push(`- **Recommended Fix:** ${iss.recommendedFix}`);
      md.push("");
    }
  }

  md.push("## Informational Maintainability Observations");
  md.push("");
  if (informationalObservations.length === 0) {
    md.push("_None._");
    md.push("");
  } else {
    for (const iss of informationalObservations) {
      md.push(`### ${iss.id} [INFO] ${iss.summary}`);
      md.push(`- **Classification:** Informational Maintainability Observation`);
      md.push(`- **Component / Location:** \`${iss.component}\` — \`${iss.file}:${iss.line}\``);
      md.push(`- **Confidence:** ${iss.confidence}`);
      md.push(`- **Reproduction Steps:** ${iss.reproductionSteps.join(" -> ")}`);
      md.push(`- **Expected:** ${iss.expected}`);
      md.push(`- **Actual:** ${iss.actual}`);
      md.push(`- **Evidence:** \`${iss.evidence}\``);
      md.push(`- **Recommended Fix:** ${iss.recommendedFix}`);
      md.push("");
    }
  }

  fs.writeFileSync(reportMdPath, md.join("\n"), "utf8");
  return report;
}

// ============================================================================
// MAIN EXECUTION
// ============================================================================
console.log(`=== SubUI V${version} Automated QA & Issue Detection ===`);
runStaticAnalysis();

runSubprocessSuite({
  name: "Core Unit Suite (verify.luau)",
  category: "unit_testing",
  cmd: process.execPath,
  args: [path.join(rootDir,"tests/run-fixture.mjs"),"core"],
  file: "tests/verify.luau",
});

runSubprocessSuite({
  name: "Overlay & Theme Contract (verify-overlay-contract.ps1)",
  category: "layout_validation",
  cmd: "powershell",
  args: ["-ExecutionPolicy", "Bypass", "-File", path.join(rootDir, "tests", "verify-overlay-contract.ps1")],
  file: "tests/verify-overlay-contract.ps1",
});

runSubprocessSuite({
  name: "SecureMode V2 Suite (run-security.mjs)",
  category: "security_runtime",
  cmd: process.execPath,
  args: [path.join(rootDir, "tests", "run-security.mjs")],
  file: "tests/verify-security.luau",
});

runSubprocessSuite({
  name: "Component & Gen2 Suite (run-components.mjs)",
  category: "interaction_testing",
  cmd: process.execPath,
  args: [path.join(rootDir, "tests", "run-components.mjs")],
  file: "tests/verify-components.luau",
});

runSubprocessSuite({
  name: "Persistence & Regression Suite (run-persistence.mjs)",
  category: "persistence_validation",
  cmd: process.execPath,
  args: [path.join(rootDir, "tests", "run-persistence.mjs")],
  file: "tests/verify-persistence.luau",
});

// Run Live Update regression suite against dist/SubUI.lua
{
  const t0 = performance.now();
  const updPath = path.join(rootDir, "tests", "verify-updates.luau");
  const bundleSrc = fs.existsSync(bundlePath) ? fs.readFileSync(bundlePath, "utf8") : "";
  const updSrc = fs.readFileSync(updPath, "utf8");
  const needle = 'local SubUI = require("./dist/SubUI")';
  const combined = updSrc.replace(needle, () => "local SubUI, fixtureRequire = (function()\n"+bundleSrc.replace("return __require(__getNode('src'))","return __require(__getNode('src')), __require")+"\nend)()\n"+fs.readFileSync(path.join(rootDir,"tests/fixture-roles.luau"),"utf8"));
  const tmpUpd = path.join(os.tmpdir(), `subui-updates-${process.pid}-${Date.now()}.luau`);
  fs.writeFileSync(tmpUpd, combined, "utf8");
  let res;
  try {
    res = spawnSync(luauBin, [tmpUpd], { cwd: rootDir, encoding: "utf8" });
  } finally {
    try { fs.unlinkSync(tmpUpd); } catch {}
  }
  const status = suiteStatus(res);
  const ok = status === "passed";
  if (status === "failed") {
    addFinding({
      category: "api_compatibility",
      severity: "critical",
      classification: "confirmed_defect",
      component: "UpdateManager",
      file: "tests/verify-updates.luau",
      line: 1,
      summary: "Live Update regression suite failed",
      reproductionSteps: ["Run node tests/run-qa.mjs"],
      expected: "Exit code 0",
      actual: `Exit ${res.status ?? "error"}`,
      evidence: ((res.stdout || "") + "\n" + (res.stderr || "")).slice(-500),
      recommendedFix: "Inspect failing assertion in tests/verify-updates.luau",
      confidence: "high",
    });
  }
  addCheck("Live Update Suite (verify-updates.luau)", "api_compatibility", status, ok ? "All 6 live update groups passed" : `Exit ${res.status}`, performance.now() - t0);
}

// Run SecureMode V3 Zero-Trust suite against dist/SubUI.lua
{
  const t0 = performance.now();
  const v3Path = path.join(rootDir, "tests", "verify-v3-zerotrust.luau");
  const bundleSrc = fs.existsSync(bundlePath) ? fs.readFileSync(bundlePath, "utf8") : "";
  const v3Src = fs.readFileSync(v3Path, "utf8");
  const needle = 'local SubUI = require("./dist/SubUI")';
  const combined = v3Src.replace(needle, () => `local SubUI = (function()\n${bundleSrc}\nend)()`);
  const tmpV3 = path.join(os.tmpdir(), `subui-v3-${process.pid}-${Date.now()}.luau`);
  fs.writeFileSync(tmpV3, combined, "utf8");
  let res;
  try {
    res = spawnSync(luauBin, [tmpV3], { cwd: rootDir, encoding: "utf8" });
  } finally {
    try { fs.unlinkSync(tmpV3); } catch {}
  }
  const status = suiteStatus(res);
  const ok = status === "passed";
  if (status === "failed") {
    addFinding({
      category: "security_runtime",
      severity: "critical",
      classification: "confirmed_defect",
      component: "SecureModeV3",
      file: "tests/verify-v3-zerotrust.luau",
      line: 1,
      summary: "SecureMode V3 Zero-Trust suite failed",
      reproductionSteps: ["Run node tests/run-qa.mjs"],
      expected: "Exit code 0",
      actual: `Exit ${res.status ?? "error"}`,
      evidence: ((res.stdout || "") + "\n" + (res.stderr || "")).slice(-500),
      recommendedFix: "Inspect failing assertion in tests/verify-v3-zerotrust.luau",
      confidence: "high",
    });
  }
  addCheck("SecureMode V3 Zero-Trust Suite (verify-v3-zerotrust.luau)", "security_runtime", status, ok ? "All 5 Zero-Trust groups passed" : `Exit ${res.status}`, performance.now() - t0);
}

const benchRes = runSubprocessSuite({
  name: "Performance Benchmark (run-bench.mjs)",
  category: "performance_benchmarking",
  cmd: process.execPath,
  args: [path.join(rootDir, "tests", "run-bench.mjs")],
  file: "tests/bench-security.luau",
});
if (benchRes.ok) {
  parseBenchmarks(benchRes.output);
}

runQaProbe();

for (const [name, args] of [
  ["Dependency graph", ["tests/verify-bundle.mjs"]],
  ["Hash and version parity", ["bundle.mjs", "--check"]],
  ["V20 headless features (8 suites)", ["tests/run-v20.mjs","1","2","3","4","5","6","7","8"]],
  ["Recovery and example", ["tests/run-recovery.mjs"]],
  ["Guide examples and source index", ["tests/check-docs.mjs"]],
  ["Standalone showcase execution", ["tests/run-standalone.mjs"]],
  ["Luau syntax", ["tests/check-syntax.mjs"]],
]) runSubprocessSuite({name, category:"integration", cmd:process.execPath, args, file:args[0]});
const dedupedIssues = deduplicateFindings(rawFindings);
const report = generateReports(dedupedIssues);

console.log(
  `QA Summary: ${report.summary.passed} passed, ${report.summary.failed} failed, ${report.summary.blocked} blocked, ${report.summary.unverified} unverified | ` +
    `${report.summary.confirmedDefects} confirmed defect(s), ${report.summary.suspectedIssues} suspected issue(s), ` +
    `${report.summary.informationalObservations} informational observation(s)`
);
console.log("Generated: QA_REPORT.json, QA_REPORT.md");

const blocking = dedupedIssues.filter(
  (i) => i.classification === "confirmed_defect" && (i.severity === "critical" || i.severity === "high")
);
if (report.summary.failed > 0 || blocking.length > 0) {
  process.exit(1);
}
process.exit(report.summary.blocked ? 2 : 0);
