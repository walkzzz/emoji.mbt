#!/usr/bin/env node
// scripts/check_ledger.mjs — 缺陷台账闭环校验（L4 反馈层）
//
// 依据《测试系统理论》L7（闭环增值）：每个缺陷必须沉淀为回归用例，否则系统
// 能力不会单调递增。本脚本把「缺陷 → 用例 → 门禁」这条链做成可执行检查：
//   1) docs/defect-ledger.md 的每条 D-xx 有合法状态（fixed / open / wontfix）；
//   2) fixed 条目必须声明回归用例，且该用例 ID（D-xx）真实出现在测试文件里；
//   3) open 条目必须写明影响面与下一步（非空），避免「发现了但没人管」；
//   4) ID 不重复，且台账与测试代码双向可追溯。
//
// 用法 / Usage: node scripts/check_ledger.mjs [--ledger docs/defect-ledger.md]

import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";

const argv = process.argv.slice(2);
const arg = (name, fallback) => {
  const i = argv.indexOf(`--${name}`);
  return i >= 0 && i + 1 < argv.length ? argv[i + 1] : fallback;
};
const LEDGER = arg("ledger", "docs/defect-ledger.md");
const VALID = new Set(["fixed", "open", "wontfix"]);

function walk(dir, acc = []) {
  for (const name of readdirSync(dir)) {
    if (name === "_build" || name === "node_modules" || name === ".git" || name === ".mooncakes") continue;
    const p = join(dir, name);
    const st = statSync(p);
    if (st.isDirectory()) walk(p, acc);
    else if (/_test\.mbt$|_wbtest\.mbt$/.test(name)) acc.push(p);
  }
  return acc;
}

const testSources = walk(".")
  .map((p) => ({ path: p.replace(/\\/g, "/"), text: readFileSync(p, "utf8") }))
  .filter((f) => !f.path.startsWith("scripts/"));

let ledger;
try {
  ledger = readFileSync(LEDGER, "utf8");
} catch {
  console.error(`check_ledger: cannot read ${LEDGER}`);
  process.exit(2);
}

const rows = ledger
  .split(/\r?\n/)
  .filter((l) => /^\|\s*D-\d+/.test(l))
  .map((l) =>
    l
      .split("|")
      .slice(1, -1)
      .map((c) => c.trim()),
  );

if (rows.length === 0) {
  console.error(`check_ledger: no D-xx rows found in ${LEDGER}`);
  process.exit(1);
}

const problems = [];
const seen = new Set();
for (const cells of rows) {
  const id = cells[0];
  const status = (cells[cells.length - 1] || "").replace(/[`*]/g, "").toLowerCase();
  if (seen.has(id)) problems.push(`${id}: duplicate id`);
  seen.add(id);
  if (!VALID.has(status)) {
    problems.push(`${id}: invalid status "${status}" (expect fixed/open/wontfix)`);
    continue;
  }
  if (status === "fixed") {
    const regression = cells[cells.length - 2] || "";
    if (regression.length < 3) problems.push(`${id}: fixed but 回归用例 column is empty`);
    const cited = testSources.filter((f) => f.text.includes(id));
    // 证据可以有两种形态：① 测试代码里出现 D-xx；② 「回归/证据」列给出仓库内真实存在的
    // 文件（用于"修复发生在生成器 / CI 配置"这类无 .mbt 回归的条目）。
    const evidencePaths = [...regression.matchAll(/`([^`]+)`/g)]
      .map((m) => m[1].trim())
      .filter((s) => /[./]/.test(s) && !s.includes(" "));
    const evidenceOk = evidencePaths.some((s) => existsSync(s));
    if (cited.length === 0 && !evidenceOk) {
      problems.push(
        `${id}: fixed but neither a test citing ${id} nor an existing evidence file in the 回归/证据 column`,
      );
    }
  }
  if (status === "open") {
    const fix = cells[cells.length - 2] || "";
    if (fix.length < 3) problems.push(`${id}: open but 下一步/影响面 column is empty`);
  }
}

// 反向：测试里引用了台账中不存在的 D-xx
const citedInTests = new Set();
for (const f of testSources) {
  for (const m of f.text.matchAll(/D-\d+/g)) citedInTests.add(m[0]);
}
for (const id of citedInTests) {
  if (!seen.has(id)) problems.push(`${id}: cited by tests but missing from ${LEDGER}`);
}

if (problems.length > 0) {
  for (const p of problems) console.error(`FAIL: ${p}`);
  process.exit(1);
}
console.log(`check_ledger: ${rows.length} entries, all closed loops verified (${LEDGER})`);