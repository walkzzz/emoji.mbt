#!/usr/bin/env node
// scripts/metrics.mjs — emoji.mbt 质量状态向量采集（L2 观测层）
//
// 依据《测试系统理论》§6：S(t) = (p, cΔ, d, e, τ, tfb, f)。本脚本采集其中可自动
// 获得的分量，并把结果写入 docs/metrics.json + docs/metrics.md（可入库、可比对）：
//   p    测试通过率（moon test --target native）
//   cΔ   变更覆盖率（cobertura 行命中 ∩ git diff 新增/修改行）
//   tfb  测试反馈时长（覆盖率采集一次全量测试的墙钟时间）
//   f    不稳定用例率（同一套用例重复 N 次，失败次数 / N）
//   d/e/τ 缺陷密度/逃逸率/MTTR 属于外环（缺陷台账）指标，来自 docs/defect-ledger.md，
//        由 scripts/check_ledger.mjs 单独校验，不在本脚本内臆造。
//
// 用法 / Usage:
//   node scripts/metrics.mjs                     # 采集并写 docs/metrics.{json,md}
//   node scripts/metrics.mjs --check             # 采集并做门禁判定（失败退出 1）
//   node scripts/metrics.mjs --repeat 3 --base origin/main
//   MOON=/path/to/moon node scripts/metrics.mjs

import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";

const argv = process.argv.slice(2);
const arg = (name, fallback) => {
  const i = argv.indexOf(`--${name}`);
  return i >= 0 && i + 1 < argv.length ? argv[i + 1] : fallback;
};
const flag = (name) => argv.includes(`--${name}`);

const MOON = process.env.MOON || "moon";
const REPEAT = Number(arg("repeat", "2"));
const BASE = arg("base", "HEAD");
const JSON_OUT = arg("json", "docs/metrics.json");
const MD_OUT = arg("md", "docs/metrics.md");
const CHECK = flag("check");

const CORE_MIN = 95;
const LIB_MIN = 90;
const DIFF_MIN = 80;

const startedAt = new Date();

function run(cmd, args, opts = {}) {
  const t0 = Date.now();
  const r = spawnSync(cmd, args, {
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
    ...opts,
  });
  return {
    code: r.status === null ? -1 : r.status,
    out: (r.stdout || "") + (r.stderr || ""),
    ms: Date.now() - t0,
  };
}

const fail = (msg) => {
  console.error(`metrics: ${msg}`);
  process.exit(2);
};

if (run(MOON, ["version"]).code !== 0) {
  fail(`cannot run moon (${MOON}); set MOON=/path/to/moon`);
}

const toolchain = run(MOON, ["version"]).out.trim().split("\n")[0];
const commit = run("git", ["rev-parse", "--short", "HEAD"]).out.trim();
const dirty = run("git", ["status", "--porcelain"]).out.trim().length > 0;

// ---------- p / tfb：覆盖率采集一次全量测试 ----------
const covRun = run(MOON, ["test", "--target", "native", "--enable-coverage"]);
const totalMatch = covRun.out.match(/Total tests: (\d+), passed: (\d+), failed: (\d+)/);
const total = totalMatch ? Number(totalMatch[1]) : 0;
const passed = totalMatch ? Number(totalMatch[2]) : 0;
const failed = totalMatch ? Number(totalMatch[3]) : 0;
const passRate = total > 0 ? passed / total : 0;
if (covRun.code !== 0 && !totalMatch) {
  console.error(covRun.out.slice(-4000));
  fail("moon test --enable-coverage failed");
}

// ---------- 覆盖率：full_summary + cobertura ----------
const summaryRun = run(MOON, ["coverage", "report", "-f", "full_summary"]);
if (summaryRun.code !== 0) fail("moon coverage report (full_summary) failed");

const files = [];
for (const raw of summaryRun.out.split(/\r?\n/)) {
  const line = raw.trim();
  const m = line.match(/^(.*?):\s*(\d+)\/(\d+)$/);
  if (!m) continue;
  const path = m[1].replace(/\\/g, "/");
  if (path === "Total") continue;
  files.push({ path, covered: Number(m[2]), total: Number(m[3]) });
}

const bucket = (p) => {
  if (p.includes("data/")) return "generated";
  if (p.includes("examples/") || p.includes("playground/")) return "demo";
  if (p.includes("cmd/")) return "cli";
  return p.startsWith("verify/") ? "verify" : "core";
};
const sum = (list, pred) =>
  list.filter(pred).reduce((a, f) => [a[0] + f.covered, a[1] + f.total], [0, 0]);

const [coreC, coreT] = sum(files, (f) => ["core", "verify"].includes(bucket(f.path)));
const [libC, libT] = sum(files, (f) => ["core", "verify", "cli"].includes(bucket(f.path)));
const corePct = coreT ? (100 * coreC) / coreT : 100;
const libPct = libT ? (100 * libC) / libT : 100;

// cobertura → 行命中（用于变更覆盖率）
const cobPath = ".metrics-cobertura.xml";
const cobRun = run(MOON, ["coverage", "report", "-f", "cobertura", "-o", cobPath]);
let lineHits = new Map(); // path -> Map<line, hits>
if (cobRun.code === 0 && existsSync(cobPath)) {
  const xml = readFileSync(cobPath, "utf8");
  const classRe = /<class[^>]*filename="([^"]+)"[^>]*>([\s\S]*?)<\/class>/g;
  let cm;
  while ((cm = classRe.exec(xml))) {
    const path = cm[1].replace(/\\/g, "/").replace(/^\.\//, "");
    const map = lineHits.get(path) || new Map();
    const lineRe = /<line[^>]*number="(\d+)"[^>]*hits="(\d+)"/g;
    let lm;
    while ((lm = lineRe.exec(cm[2]))) {
      map.set(Number(lm[1]), Number(lm[2]));
    }
    lineHits.set(path, map);
  }
} else {
  console.warn("metrics: cobertura report unavailable; diff coverage skipped");
}

// ---------- cΔ：git diff 变更行 ∩ 覆盖率 ----------
const diffRun = run("git", ["diff", "--unified=0", "--no-color", BASE]);
const changed = new Map(); // path -> Set<line>
{
  let cur = null;
  for (const line of diffRun.out.split(/\r?\n/)) {
    const fm = line.match(/^\+\+\+ b\/(.+)$/);
    if (fm) {
      cur = fm[1].replace(/\\/g, "/");
      if (!changed.has(cur)) changed.set(cur, new Set());
      continue;
    }
    const hm = line.match(/^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/);
    if (hm && cur) {
      const start = Number(hm[1]);
      const count = hm[2] === undefined ? 1 : Number(hm[2]);
      for (let n = start; n < start + count; n++) changed.get(cur).add(n);
    }
  }
}

let diffTotal = 0;
let diffCovered = 0;
const diffFiles = [];
for (const [path, lines] of changed) {
  if (path.startsWith("data/") || path.includes("examples/") || path.includes("playground/")) continue;
  const hits = lineHits.get(path) || lineHits.get(path.replace(/^.*?emoji\.mbt\//, ""));
  if (!hits) continue;
  let t = 0;
  let c = 0;
  for (const n of lines) {
    if (hits.has(n)) {
      t += 1;
      if (hits.get(n) > 0) c += 1;
    }
  }
  if (t > 0) diffFiles.push({ path, covered: c, total: t });
  diffTotal += t;
  diffCovered += c;
}
const diffPct = diffTotal ? (100 * diffCovered) / diffTotal : 100;

// ---------- f：不稳定用例率 ----------
const flakyRuns = [];
for (let i = 0; i < REPEAT; i++) {
  const r = run(MOON, ["test", "--target", "native"]);
  const m = r.out.match(/Total tests: (\d+), passed: (\d+), failed: (\d+)/);
  flakyRuns.push({ ok: r.code === 0, ms: r.ms, total: m ? Number(m[1]) : 0, failed: m ? Number(m[3]) : -1 });
}
const failedRuns = flakyRuns.filter((r) => !r.ok).length;
const flakyRate = REPEAT ? failedRuns / REPEAT : 0;
const tfbMs = Math.min(...flakyRuns.map((r) => r.ms));

// ---------- 测试清单（按文件） ----------
const outline = run(MOON, ["test", "--target", "native", "--outline"]);
const outlineLines = outline.out.split(/\r?\n/).filter((l) => l.trim().length > 0);
const outlineCount = outline.code === 0 ? outlineLines.length : 0;

// ---------- 汇总与门禁 ----------
const gates = [
  { id: "p", label: "通过率 = 100%", ok: failed === 0 && total > 0, detail: `${passed}/${total}` },
  { id: "core", label: `核心覆盖率 >= ${CORE_MIN}%`, ok: corePct >= CORE_MIN, detail: `${coreC}/${coreT} = ${corePct.toFixed(1)}%` },
  { id: "lib", label: `库覆盖率 >= ${LIB_MIN}%`, ok: libPct >= LIB_MIN, detail: `${libC}/${libT} = ${libPct.toFixed(1)}%` },
  { id: "diff", label: `变更覆盖率 >= ${DIFF_MIN}%（base ${BASE}）`, ok: diffPct >= DIFF_MIN, detail: `${diffCovered}/${diffTotal} = ${diffPct.toFixed(1)}%` },
  { id: "flaky", label: "不稳定用例率 = 0", ok: flakyRate === 0, detail: `${failedRuns}/${REPEAT} 次运行失败` },
];
const allOk = gates.every((g) => g.ok);

const payload = {
  generated_at: startedAt.toISOString(),
  toolchain,
  commit,
  working_tree_dirty: dirty,
  repeat: REPEAT,
  diff_base: BASE,
  state: {
    p: Number(passRate.toFixed(4)),
    diff_coverage: Number((diffPct / 100).toFixed(4)),
    tfb_ms: tfbMs,
    flaky_rate: Number(flakyRate.toFixed(4)),
  },
  tests: { total, passed, failed, outline_lines: outlineCount },
  coverage: {
    core: { covered: coreC, total: coreT, pct: Number(corePct.toFixed(1)) },
    library: { covered: libC, total: libT, pct: Number(libPct.toFixed(1)) },
    files: files.map((f) => ({ ...f, bucket: bucket(f.path) })),
  },
  diff: { covered: diffCovered, total: diffTotal, pct: Number(diffPct.toFixed(1)), files: diffFiles },
  gates,
  pass: allOk,
};

if (cobRun.code === 0 && existsSync(cobPath)) {
  try {
    const { unlinkSync } = await import("node:fs");
    unlinkSync(cobPath);
  } catch {}
}

mkdirSync(dirname(JSON_OUT), { recursive: true });
writeFileSync(JSON_OUT, JSON.stringify(payload, null, 2) + "\n");

const md = [];
md.push("# 质量状态向量（自动采集）");
md.push("");
md.push(`> 生成时间 ${startedAt.toISOString()} · commit \`${commit}\`${dirty ? "（工作区有未提交改动）" : ""} · 工具链 \`${toolchain}\``);
md.push("> 采集：`node scripts/metrics.mjs`（理论见 `docs/test-strategy.md` §L2）");
md.push("");
md.push("## 状态向量 S(t)");
md.push("");
md.push("| 分量 | 含义 | 实测 | 门禁 | 判定 |");
md.push("| --- | --- | --- | --- | --- |");
const stateRows = [
  ["p", "测试通过率", `${passed}/${total}`, "100%"],
  ["cΔ", "变更覆盖率", `${diffCovered}/${diffTotal} = ${diffPct.toFixed(1)}%`, `>= ${DIFF_MIN}%`],
  ["tfb", "反馈时长（全量 native）", `${tfbMs} ms`, "记录趋势"],
  ["f", "不稳定用例率", `${failedRuns}/${REPEAT}`, "0"],
];
for (const [k, label, value, gate] of stateRows) {
  const g = gates.find((x) => x.id === (k === "cΔ" ? "diff" : k === "tfb" ? "core" : k === "f" ? "flaky" : k));
  const verdict = k === "tfb" ? "—" : g && g.ok ? "PASS" : "FAIL";
  md.push(`| ${k} | ${label} | ${value} | ${gate} | ${verdict} |`);
}
md.push("");
md.push("d（缺陷密度）、e（逃逸率）、τ（MTTR）来自 `docs/defect-ledger.md`，由 `node scripts/check_ledger.mjs` 校验关联用例存在性。");
md.push("");
md.push("## 覆盖率（逐文件）");
md.push("");
md.push("| 文件 | 分层 | 覆盖 / 总行 | 覆盖率 |");
md.push("| --- | --- | --- | --- |");
for (const f of files.sort((a, b) => a.path.localeCompare(b.path))) {
  const pct = f.total ? ((100 * f.covered) / f.total).toFixed(1) : "100.0";
  md.push(`| ${f.path} | ${bucket(f.path)} | ${f.covered}/${f.total} | ${pct}% |`);
}
md.push("");
md.push(`核心（root + verify）**${coreC}/${coreT} = ${corePct.toFixed(1)}%**；库（含 CLI）**${libC}/${libT} = ${libPct.toFixed(1)}%**。`);
md.push("");
if (diffFiles.length > 0) {
  md.push("## 变更覆盖率明细");
  md.push("");
  md.push("| 文件 | 变更行覆盖 / 变更行 |");
  md.push("| --- | --- |");
  for (const f of diffFiles) md.push(`| ${f.path} | ${f.covered}/${f.total} |`);
  md.push("");
}
md.push("## 门禁");
md.push("");
for (const g of gates) md.push(`- ${g.ok ? "PASS" : "FAIL"} — ${g.label}：${g.detail}`);
md.push("");
md.push(`总体：**${allOk ? "PASS" : "FAIL"}**`);
md.push("");
writeFileSync(MD_OUT, md.join("\n"));

console.log(
  `metrics: p=${passed}/${total} core=${corePct.toFixed(1)}% lib=${libPct.toFixed(1)}% ` +
    `cΔ=${diffPct.toFixed(1)}% (${diffCovered}/${diffTotal}) flaky=${failedRuns}/${REPEAT} tfb=${tfbMs}ms`,
);
console.log(`metrics: wrote ${JSON_OUT}, ${MD_OUT}`);
if (CHECK && !allOk) {
  for (const g of gates.filter((x) => !x.ok)) console.error(`FAIL: ${g.label} — ${g.detail}`);
  process.exit(1);
}