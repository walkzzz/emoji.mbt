# 架构设计

> 评审对象：walkzzz/emoji.mbt 0.3.0。本文描述数据管线、查询路径、复杂度与设计边界。

## 1. 一句话定位

纯 MoonBit emoji **查表库**：运行时只做二分/哈希检索与迭代，码点运算全部在生成期完成；
四目标（native / wasm / wasm-gc / js）共用同一份代码，零 FFI、零运行时第三方依赖。

## 2. 分层

| 层 | 目录 | 职责 |
|---|---|---|
| L0 数据 | `data/` | `gen.mbtx` 从上游 `gen.rs` 物化的静态表（禁止手改） |
| L1 根包 | 根目录 | 类型（`Emoji` / `Group` / `SkinTone` / `Version`）、查询、分组、肤色、增值 API |
| L1.5 索引 | `search_index.mbt` / `extract.mbt` / `api_extra.mbt` | 预计算名称、名称哈希、glyph 索引、getter 与计数 |
| L2 证明 | `verify/` | 5 个 `moon prove` 目标，均被实现真实调用 |
| L3 工具 | `cmd/main` | CLI（ls/search/find/show/count） |
| L3 演示 | `examples/tour`、`playground/` | 可运行示例与浏览器导出层 |
| L3 展示 | `docs/` | GitHub Pages 与文档 |

依赖方向单一：根包 → data / verify；工具与演示 → 根包；无反向依赖。

## 3. 数据管线

```text
.vendor/emojis-0.9.1.crate（crates.io 原始 tarball，128 KB，sha256 固定）
        │  node scripts/extract_upstream.mjs（纯 Node 解包 + 逐文件 sha256 校验）
        ▼
data/upstream/emojis-0.9.1/src/gen/*.rs（解包产物，gitignore，可由 crate 逐字节重建）
        │  data/gen.mbtx（开发期，可依赖 async/x）+ moon fmt
        ▼
data/emoji_data.mbt（glyphs / names / shortcodes / versions / groups / base_idxs / variant_ns / tone_idxs）
data/index_data.mbt（glyph_index / default_idxs / 版本映射）
        │  运行时只读
        ▼
根包查询与索引
```

- `data/*.mbt` 由生成器产出，文件头标注 DO NOT EDIT；数据贡献者只改生成器或上游数据源。
- 上游输入可复现：`.vendor/emojis-0.9.1.crate` 是唯一真源（sha256 钉在 `scripts/extract_upstream.mjs`），`data/upstream/` 是解包产物、不入库。CI job `data-repro` 跑「解包 → `moon run data/gen.mbtx` → `moon fmt` → `git diff --exit-code`」，数据表与生成器一旦漂移即红。
- 运行时库零 `moonbitlang/async`、零 `moonbitlang/x`（GAP-2 已披露）。
- 默认子集：`default_idxs` = 1,923 条；全表 3,963 条（含肤色/ZWJ 变体）。

## 4. 查询路径与复杂度

| 操作 | 路径 | 复杂度 | 首次成本 |
|---|---|---|---|
| `get(glyph)` | 压缩 glyph 表二分 | O(log n) | — |
| `get_by_name(name)` | 名称哈希（0.3.0） | O(1) | 构建 1,923 项哈希 |
| `get_by_shortcode(s)` | 短码反查二分/表 | O(log n) | — |
| `search(term)` | 预计算小写名称线性扫描（0.3.0） | O(n) 但无每次 lower 分配 | 构建 1,923 个小写名称 |
| `extract(text)` | 全表 glyph 索引 + 最长匹配 | O(n × W)，W ≤ 16 | 构建 3,963 项 glyph 索引 |
| `Group::count()` | 分组计数表（0.3.0） | O(1) | 一次 O(n) 聚合 |
| `iter()` | 惰性映射 default_idxs | O(1) 起步，每项 O(1) | — |
| 肤色族 | base/variant/tone 偏移 | O(k)，k ≤ 26 | — |
| 版本过滤 | 有序版本映射 + 谓词 | O(n) 迭代 | — |

索引均为**惰性缓存**（`Array[Map?]`），不改变公开 API 的纯函数语义；首次调用支付构建成本。

## 5. 关键设计决策

1. **字段私有、构造内部化**：`Emoji` 不暴露构造器，避免下游构造出与数据表不一致的记录；
   0.3.0 通过 getter（`name` / `group` / `shortcodes` / `emoji_version`）补齐读能力。
2. **Option 而非异常**：查询未命中、肤色不适用统一返回 `None`，调用方无需 catch。
3. **最短路径优先**：glyph 二分、名称哈希、短码表；search 保持线性但复用预计算，语义与 0.2.0 完全一致。
4. **提取按最长匹配**：文本提取从最大 16 字符窗口递减匹配，保证肤色与 ZWJ 序列不被拆散。
5. **证明即使用**：5 个 proof 函数均接入实现（中点、肤色域、族偏移、版本比较、默认子集）。
6. **零全局可变状态**：除惰性索引缓存外无全局写入；缓存只读语义等价。

## 6. 边界与非目标

- 不做 emoji 渲染/字体；不做自然语言语义分析；不做网络/文件 IO（CLI 只读 argv）。
- `search` 仍是 O(n)（1,923 条预计算后约 130 µs），trigram 倒排列为 0.4.0 候选。
- 不提供 trait/自定义数据源扩展点（查表库取舍，见 `docs/known-gaps.md`）。

## 7. 相关文档

- [性能实测](performance.md) · [生态对比](comparison.md) · [立项自评](assessment.md)
- [API 地图](api_map.md) · [测试报告](TEST_REPORT.md) · [已知边界](known-gaps.md)