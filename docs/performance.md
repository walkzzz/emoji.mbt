# 性能实测与优化

> 环境：Windows 11 + MoonBit 工具链 + native release；命令：`moon bench --target native`。
> 数据：1,923 个默认肤色 emoji（全表 3,963）。数字为 2026-11-23 实测均值。

## 1. 基准结果（0.3.0）

| 基准 | 均值 | 说明 |
|---|---|---|
| `get_glyph_hit` | 340 ns | glyph 二分命中 |
| `get_glyph_miss` | 196 ns | glyph 未命中 |
| `get_by_shortcode` | 252 ns | 短码查询 |
| `get_by_name_hash` | **190 ns** | 名称哈希（0.3.0 新增） |
| `iter_take_100` | 18.8 µs | 惰性迭代前 100 项 |
| `count` | 94 ns | 默认子集计数 |
| `search_face` | **130 µs** | 名称子串搜索（预计算小写） |
| `extract_mixed` | **69 µs** | 从混合文本提取 4 个 emoji |
| `group_count` | **94 ns** | 分组计数（0.3.0 预计算） |
| `skin_family_6` | 2.06 µs | 6 档肤色族展开 |
| `skin_family_26` | 6.95 µs | 26 档双人肤色族展开 |

## 2. 0.2.0 → 0.3.0 变化

| 项目 | 0.2.0 | 0.3.0 | 变化 |
|---|---|---|---|
| `get_by_name` | O(n) 线性（亚毫秒） | **190 ns**（哈希） | 复杂度关闭 O(n) |
| `search` | 214 µs（每次 1,923 次 `to_lower`） | **130 µs**（预计算小写） | 约 1.6× |
| `Group::count` | 530 µs（每次全量遍历） | **94 ns**（预计算 9 组） | 约 5,600× |
| `extract` | 无 | **69 µs** / 4 个 emoji | 新增能力 |

说明：search 仍是 O(n) 线性扫描（每次调用 `contains`），预计算只消除小写分配；
真正的子串倒排（trigram）列为 0.4.0 候选，需先验证 wasm 初始化预算（GAP-4）。

## 3. 初始化成本

索引均为惰性构建，首次调用支付：

| 索引 | 条目 | 首次调用 |
|---|---|---|
| 小写名称 | 1,923 | 首次 `search` |
| 名称哈希 | 1,923 | 首次 `get_by_name` |
| glyph 索引 | 3,963 | 首次 `extract` |
| 分组计数 | 9（聚合 1,923） | 首次 `Group::count` |

基准在 `emoji_bench_test.mbt` 中预热索引，避免把首次构建计入均值。

## 4. 复现

```bash
moon bench --target native
moon test --target native --release   # 含基准文件，确保全绿
```

## 5. 与上游/同类对比（定性）

| 项目 | 查询 | 名称搜索 | 文本提取 |
|---|---|---|---|
| emoji.mbt 0.3.0 | glyph 二分 / 名称哈希 | 线性 + 预计算，130 µs | 最长匹配，69 µs |
| Rust `emojis` 0.9.1 | 二分（上游） | 无内建搜索 | 无 |
| Python `emoji` | 字典/列表扫描 | `emojize` 反向解析 | 正则拼接 |

同机对比数据未采集；不写未实测的倍数。

## 6. 资源占用

- 运行时依赖：仅 `moonbitlang/core`。
- 数据表：约 2.3 MB JS 产物（全表 3,963 条；gzip 后约 0.8 MB）。
- 索引缓存：小写名称/哈希/glyph 索引按需分配，约数 MB 上限（随使用增长，不预分配）。
- 无后台线程、无文件/网络句柄。

## 7. 已知性能边界

- `search` 线性（GAP-4）：1,923 条 130 µs；高频搜索建议配合 `get_by_name` 或 `extract`。
- `iter()` 每项构造 `Emoji`（GAP-5）：100 项 18.8 µs；零分配视图为 0.4.0 议题。
- 索引首次构建不计入稳态基准，但冷启动用户可感知（约毫秒级）。