#!/usr/bin/env node
/**
 * 从 vendor 的 emojis crate 还原 data/upstream/emojis-0.9.1/。
 *
 * 为什么这么做：data/upstream/ 是生成器 data/gen.mbtx 的输入。若不入库，CI 无法复现
 * data/emoji_data.mbt 与 data/index_data.mbt，D-01 那类「索引错配」只能靠人工发现。
 * 直接提交解包结果约 1.20 MB（其中 856 KB 是上游一个生成的 Rust 文件）；提交 128 KB 的
 * 原始 crates.io 发布物等价且更小，解包逻辑在本文件里，可逐字节复现。
 *
 * 用法：
 *   node scripts/extract_upstream.mjs                解包 → data/upstream/，并逐文件校验 sha256
 *   node scripts/extract_upstream.mjs --check        只校验工作区已解包内容，不写盘（CI 前置检查）
 *   node scripts/extract_upstream.mjs --emit-manifest 由 crate 重新生成 .vendor/manifest.json
 *
 * 真源：.vendor/emojis-0.9.1.crate（crates.io 原始发布物，sha256 固定在本文件）
 * 清单：.vendor/manifest.json（逐文件 sha256，防止 tar 解析回归）
 * 纯 Node 实现（zlib + 手写 tar 解析），零第三方依赖，与 scripts/metrics.mjs 同构。
 */

import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { gunzipSync } from "node:zlib";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const CRATE = join(ROOT, ".vendor", "emojis-0.9.1.crate");
const MANIFEST = join(ROOT, ".vendor", "manifest.json");
const OUT = join(ROOT, "data", "upstream");
const CRATE_SHA256 =
  "589871e639330783bc20ad89d32ac1b049e02c273d96c907ca27478c8bc674a2";
const PREFIX = "emojis-0.9.1/";

const args = new Set(process.argv.slice(2));
const CHECK_ONLY = args.has("--check");
const EMIT_MANIFEST = args.has("--emit-manifest");

const sha256 = (buf) => createHash("sha256").update(buf).digest("hex");
const rel = (p) => p.slice(ROOT.length + 1).split("\\").join("/");

function die(msg) {
  console.error("FAIL: " + msg);
  process.exit(1);
}

/** 读 NUL 结尾字段 */
function cstr(buf, off, len) {
  let end = off;
  while (end < off + len && buf[end] !== 0) end += 1;
  return buf.toString("utf8", off, end);
}

/** 极简 tar 解析：只取常规文件，跳过目录/PAX/GNU 扩展头（crate 不使用） */
function parseTar(tar) {
  const files = new Map();
  let off = 0;
  while (off + 512 <= tar.length) {
    const h = tar.subarray(off, off + 512);
    let zero = true;
    for (let i = 0; i < 512; i += 1) {
      if (h[i] !== 0) {
        zero = false;
        break;
      }
    }
    if (zero) break; // 结束标记：两个全零块
    const name = cstr(h, 0, 100);
    const sizeField = cstr(h, 124, 12).trim();
    const size = sizeField ? parseInt(sizeField, 8) : 0;
    const type = h[156] === 0 ? "0" : String.fromCharCode(h[156]);
    const prefix = cstr(h, 345, 155);
    const full = prefix ? prefix + "/" + name : name;
    off += 512;
    if (type === "0") files.set(full, tar.subarray(off, off + size));
    off += Math.ceil(size / 512) * 512;
  }
  return files;
}

if (!existsSync(CRATE)) die("缺少 " + rel(CRATE) + "（vendor 源文件丢失）");
const crate = readFileSync(CRATE);
const crateHash = sha256(crate);
if (crateHash !== CRATE_SHA256) {
  die(rel(CRATE) + " sha256 不匹配：期望 " + CRATE_SHA256 + "，实际 " + crateHash);
}

const entries = [...parseTar(gunzipSync(crate)).entries()]
  .filter(([n]) => n.startsWith(PREFIX) && !n.endsWith("/"))
  .map(([n, buf]) => ({ path: n.slice(PREFIX.length), sha256: sha256(buf), bytes: buf.length, buf }))
  .sort((a, b) => (a.path < b.path ? -1 : 1));
if (entries.length === 0) die("crate 内没有 " + PREFIX + " 下的文件");

const totalBytes = entries.reduce((s, e) => s + e.bytes, 0);

if (EMIT_MANIFEST) {
  const manifest = {
    schema: "vendor-crate@1",
    source: "emojis 0.9.1 (crates.io)",
    license: "MIT OR Apache-2.0",
    crate: "emojis-0.9.1.crate",
    sha256: CRATE_SHA256,
    files: entries.map(({ path, sha256: h, bytes }) => ({ path, sha256: h, bytes })),
  };
  writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2) + "\n");
  console.log("manifest written: " + entries.length + " files → .vendor/manifest.json");
}

// manifest 一致性：crate 内容必须与入库清单完全对应（防止 tar 解析改动悄悄生效）
if (!existsSync(MANIFEST)) die("缺少 .vendor/manifest.json（先跑 --emit-manifest）");
const manifest = JSON.parse(readFileSync(MANIFEST, "utf8"));
if (manifest.sha256 !== CRATE_SHA256) die("manifest.sha256 与脚本内 CRATE_SHA256 不一致");
const want = new Map(manifest.files.map((f) => [f.path, f.sha256]));
const gotPaths = new Set(entries.map((e) => e.path));
const missingInCrate = [...want.keys()].filter((p) => !gotPaths.has(p));
const missingInManifest = [...gotPaths].filter((p) => !want.has(p));
if (missingInCrate.length || missingInManifest.length) {
  die(
    "manifest 与 crate 文件集不一致：crate 缺 " +
      missingInCrate.length +
      " / manifest 缺 " +
      missingInManifest.length,
  );
}
for (const e of entries) {
  if (want.get(e.path) !== e.sha256) die("crate 内文件哈希与 manifest 不符：" + e.path);
}

let written = 0;
let unchanged = 0;
const stale = [];

for (const e of entries) {
  if (e.path.split("/").includes("..")) die("拒绝非法路径：" + e.path);
  const dest = join(OUT, "emojis-0.9.1", ...e.path.split("/"));
  const current = existsSync(dest) ? readFileSync(dest) : null;
  if (current === null) {
    if (CHECK_ONLY) {
      stale.push("missing: " + e.path);
      continue;
    }
    mkdirSync(dirname(dest), { recursive: true });
    writeFileSync(dest, e.buf);
    written += 1;
    continue;
  }
  if (sha256(current) === e.sha256) {
    unchanged += 1;
    continue;
  }
  if (CHECK_ONLY) {
    stale.push("mismatch: " + e.path);
    continue;
  }
  writeFileSync(dest, e.buf);
  written += 1;
}

const kib = Math.round(totalBytes / 102.4) / 10;
if (stale.length) {
  die("工作区内容与 crate 不一致（" + stale.length + " 个文件）：\n  " + stale.join("\n  "));
}

console.log(
  (CHECK_ONLY ? "verified" : "extracted") +
    " " +
    entries.length +
    " files (" +
    kib +
    " KiB) → data/upstream/emojis-0.9.1" +
    (CHECK_ONLY ? "" : " [rewritten " + written + " / unchanged " + unchanged + "]") +
    "; crate sha256 + manifest OK",
);