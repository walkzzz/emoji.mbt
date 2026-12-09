#!/usr/bin/env node
// 展示页门禁：构建 playground.js、验证 10 个导出与语义、检查页面结构与文档链接、核对口径数字。

import { existsSync, copyFileSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { spawnSync } from "node:child_process";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const DOCS = join(ROOT, "docs");
const INDEX = join(DOCS, "index.html");
const APP = join(DOCS, "app.js");
const CSS = join(DOCS, "style.css");
const JS_BUILD = join(ROOT, "_build/js/release/build/playground/playground.js");
const JS_DOCS = join(DOCS, "playground.js");

let failures = 0;
let checks = 0;
function check(name, ok, detail) {
  checks += 1;
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}${detail ? `  (${detail})` : ""}`);
  if (!ok) failures += 1;
}

check("docs/index.html exists", existsSync(INDEX));
if (!existsSync(INDEX)) process.exit(1);

const html = readFileSync(INDEX, "utf8");
const appJs = readFileSync(APP, "utf8");
const css = readFileSync(CSS, "utf8");

check("index.html mentions emoji.mbt + 1,923", html.includes("emoji.mbt") && html.includes("1,923"));
check("index.html loads app.js / style.css", html.includes("app.js") && html.includes("style.css"));
check("app.js imports playground.js", appJs.includes('from "./playground.js"'));

const sections = ["features", "demo", "start", "api", "quality", "docs"];
check(
  "分区锚点齐全",
  sections.every((id) => html.includes(`id="${id}"`) && html.includes(`href="#${id}"`)),
  sections.join(", "),
);
check("顶部导航存在", html.includes('class="nav"'));

const hooks = [
  "hero-wall",
  "hero-count",
  "hero-version",
  "hero-status",
  "search-q",
  "search-out",
  "inspect-q",
  "inspect-out",
  "skin-q",
  "skin-out",
  "extract-text",
  "extract-out",
  "random-n",
  "random-out",
];
for (const id of hooks) check(`演示钩子: ${id}`, html.includes(`id="${id}"`));
for (const run of ["search", "inspect", "skin", "extract", "random", "hero"]) {
  check(`演示动作: data-run=${run}`, html.includes(`data-run="${run}"`));
}

check("主题切换按钮", html.includes('id="theme-toggle"'));
check("主题持久化", appJs.includes("emoji-mbt-theme") && appJs.includes("localStorage"));
check("深浅主题样式", css.includes("[data-theme='dark']"));
check("无外链 CDN 静态资源", !/https?:\/\/[^"']+\.(css|js)(\?|")/.test(html));
check(
  "Open Graph 信息",
  ["og:title", "og:description", "og:url"].every((key) => html.includes(key)),
);

const moduleLinks = [...html.matchAll(/blob\/main\/([^")\s]+)/g)].map((match) => match[1]);
check(
  "文档 / 代码链接 ≥ 6 且目标存在",
  moduleLinks.length >= 6 && moduleLinks.every((rel) => existsSync(join(ROOT, rel))),
  `${moduleLinks.length} 个链接`,
);
check(
  "API 表覆盖新能力",
  ["extract", "Group::count", "Emoji::name", "get_by_name"].every((entry) =>
    html.includes(entry),
  ),
);
check("API 表行数 ≥ 12", (html.match(/<tr><td>/g) || []).length >= 12, String((html.match(/<tr><td>/g) || []).length));

const moonVersion =
  readFileSync(join(ROOT, "moon.mod"), "utf8").match(/version = "([^"]+)"/)?.[1] ?? "";
check("页面版本 = moon.mod", moonVersion.length > 0 && html.includes(`v${moonVersion}`), moonVersion);

const readme = readFileSync(join(ROOT, "README.md"), "utf8");
const tests = readme.match(/\|\s*测试\s*\|\s*\*\*(\d+)\/??\d*\*\*/)?.[1] ?? "";
const coverage = readme.match(/核心包\s*\*\*(\d+(?:\.\d+)?)%\*\*/)?.[1] ?? "";
const mutation = readme.match(/\*\*(\d+)\/(\d+) KILLED\*\*/)?.[1] ?? "";
check("页面测试数 = README", tests.length > 0 && html.includes(`${tests} × 4`), tests);
check("页面核心覆盖率 = README", coverage.length > 0 && html.includes(`核心覆盖 ${coverage}%`), coverage);
check("页面变异 = README", mutation.length > 0 && html.includes(`${mutation} / ${mutation}`), mutation);
check("页面 emoji 数 = README", html.includes("1,923"));

const build = spawnSync("moon", ["build", "--target", "js", "--release", "playground"], {
  cwd: ROOT,
  encoding: "utf8",
  shell: process.platform === "win32",
  timeout: 1800000,
});
check("build playground js", build.status === 0, (build.stderr ?? "").slice(0, 300));
if (build.status !== 0) process.exit(1);
check("playground.js build exists", existsSync(JS_BUILD));
if (!existsSync(JS_BUILD)) process.exit(1);

copyFileSync(JS_BUILD, JS_DOCS);
check("docs/playground.js exists", existsSync(JS_DOCS));

const mod = await import(pathToFileURL(JS_DOCS).href);
for (const name of [
  "emoji_version",
  "emoji_count",
  "emoji_search",
  "emoji_inspect",
  "emoji_name",
  "emoji_group",
  "emoji_stats",
  "emoji_skin",
  "emoji_extract",
  "emoji_random",
]) {
  check(`export: ${name}`, typeof mod[name] === "function");
}

check("emoji_version = moon.mod", mod.emoji_version() === moonVersion, mod.emoji_version());
check("emoji_count = 1923", mod.emoji_count() === 1923, String(mod.emoji_count()));
check("search empty folds to empty", mod.emoji_search("") === "");

const rows = (text) => text.split("\n").filter(Boolean);
const cols = (line) => line.split("\t").length;
const cat = rows(mod.emoji_search("cat"));
check("search cat 四列", cat.length > 0 && cat.every((line) => cols(line) === 4), `${cat.length} 行`);

const watch = mod.emoji_inspect("rocket").split("\t");
check("inspect 名称/短码/版本", watch.length === 4 && watch[2] === "rocket", mod.emoji_inspect("rocket"));
check("name 🚀 = rocket", mod.emoji_name("🚀") === "rocket", mod.emoji_name("🚀"));
const group = mod.emoji_group("🚀").split("\t");
check(
  "group 🚀 = TravelAndPlaces 且计数 > 0",
  group[0] === "TravelAndPlaces" && Number(group[1]) > 0,
  mod.emoji_group("🚀"),
);
const stats = rows(mod.emoji_stats());
const total = stats.reduce((sum, line) => sum + Number(line.split("\t")[1]), 0);
check("stats 9 组且总和 1,923", stats.length === 9 && total === 1923, `${stats.length} 组 / ${total}`);

const extracted = rows(mod.emoji_extract("I ❤️ 🚀"));
check(
  "extract 两行四列且含 🚀",
  extracted.length === 2 && extracted.every((line) => cols(line) === 4) &&
  extracted[1].split("\t")[0] === "🚀",
  `${extracted.length} 行`,
);
check(
  "extract 肤色变体保持完整",
  mod.emoji_extract("👍🏽").split("\t")[0] === "👍🏽",
  mod.emoji_extract("👍🏽"),
);

const skin = rows(mod.emoji_skin("👍"));
check("skin 👍 为 6 档", skin.length === 6 && skin[0] === "👍", `${skin.length} 行`);
check("skin 不支持返回原 emoji", mod.emoji_skin("🚀") === "🚀");

const random = rows(mod.emoji_random(5));
check("random(5) 为 5 行四列", random.length === 5 && random.every((line) => cols(line) === 4));
check("random 上限 40", rows(mod.emoji_random(100)).length === 40);

console.log(`\n=== pages check: ${failures === 0 ? "PASS" : `FAIL (${failures})`} · ${checks} checks ===`);
if (failures > 0) process.exit(1);