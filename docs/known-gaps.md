# 已知边界与缺口（真话台账）

> 维护者人工维护的诚实台账：记录已知缺口与平台边界，避免"宣传面与事实面漂移"。
> README 只描述能力；本文件描述边界。评审/集成前请先读此页。

## 平台与工具链

| 编号 | 描述 | 影响面 | 状态/规避 |
| --- | --- | --- | --- |
| GAP-1 | Windows 本地 `moon prove` 触发 moon 工具链 `\\?` mkdir 平台 bug（EACCES/EINVAL），证明目录创建失败；与 Z3 安装无关 | Windows 开发者本地跑 prove | **规避：WSL 通道**（moon 0.1.20261117 + Z3 4.8.12）5 goals proved 实测通过；CI prove 走 ubuntu runner。待 moon 工具链修复后关闭 |
| GAP-2 | `data/gen.mbtx`（数据生成器）依赖 `moonbitlang/async` + `moonbitlang/x` 的开发期文件/进程能力 | 开发期脚本 | 运行时库不引入这两个依赖；生成物已入库，普通使用者无需运行生成器 |
| GAP-3 | CLI 只做最小参数校验：未知命令回落到 usage，未知分组输出 `unknown group`，不做 flag/子参数解析 | `cmd/main` | 定位即演示与排查工具；生产集成应调用库 API |

| GAP-9 | **工具链漂移**：CI 的 `MOONBIT_VERSION=latest` 会引入新的 deprecation 与 `.mbtx` 排版规则。2026-12-09 实测：最新 core 把 `Compare::op_*` 判为 deprecated（已改用 `Compare::{lt,le,ge,gt}`），且对 standalone `.mbtx` 的格式化与本地 0.1.20261126 不同 | CI / 脚本 | 已处置：代码适配新命名；`fmt` job 只检查包内 `.mbt`，脚本排版以本地为准；工具链升级需在发版前一次性复核 |

| GAP-10 | **上游数据入库方式**：只有 crates.io 原始 tarball `.vendor/emojis-0.9.1.crate`（128 KB）入库，`data/upstream/` 是解包产物、被 gitignore | 想直接读上游 Rust 源码的人；全新克隆 | **已解决**：`node scripts/extract_upstream.mjs` 逐字节还原（crate sha256 钉在脚本内 + `.vendor/manifest.json` 逐文件校验），`data/upstream` 缺失时 `data/gen.mbtx` 直接给出修复命令。CI job `data-repro` 实测：解包 → 生成 → 格式化后 `data/*.mbt` 零差异 |

## 性能边界

| 编号 | 描述 | 影响面 | 状态 |
| --- | --- | --- | --- |
| GAP-4 | `search(term)` 仍是 O(n) 线性扫描（1,923 项默认子集）；0.3.0 已预计算小写名称，**130 µs**（0.2.0 为 214 µs） | 高频搜索 | 已优化常数；trigram 倒排索引为 0.4.0 候选，需先验证 wasm 初始化预算。`get_by_name` 已于 0.3.0 关闭 O(n)（名称哈希 190 ns） |
| GAP-5 | `iter()` 已惰性化（不预分配 1,923 元素），但每个元素仍按需构造 `Emoji` 结构（含短码数组引用）；`iter().take(100)` 实测约 18.8 µs | 超高频迭代 | 零分配视图属 0.4.0 API 设计议题 |
| GAP-6 | 索引均为惰性构建：小写名称/名称哈希（1,923）、glyph 索引（3,963）、分组计数（9）首次调用支付构建成本 | 冷启动 | 基准已预热索引；不影响稳态性能 |

## 测试口径（0.3.2）

- **125/125** 为 native 目标实测（2026-12-09；黑盒 52 + 白盒 45（含 19 条全量 oracle）+ 属性 9 + CLI 14 + doctest 5）。
- js / wasm / wasm-gc 同样全绿（同一测试集；四目标 `moon check --deny-warn` 零警告）。
- 覆盖率实测：核心包（排除 CLI / data / examples / playground）**99.7%**（289/290），
  库（含 CLI）**97.3%**（354/364）；门槛为核心 ≥ 95%、库 ≥ 90%；另有变更覆盖率 ≥80%、Flaky=0 门禁（`scripts/metrics.mjs`）。
- 变异测试：**50 变异点，击杀率 100%**（`scripts/mutation_test.mbtx`）。
- 形式化：`moon prove`（WSL + Z3 4.8.12）**5 goals proved / 1 package**。
- 数据可复现：`.vendor/emojis-0.9.1.crate` → `data/upstream/` → `data/*.mbt` 全链路零差异（CI `data-repro`，2026-12-09 实测）。
- 基准（native release，`moon bench`）：glyph 340 ns、名称哈希 190 ns、短码 252 ns、
  `search` 130 µs、`extract` 69 µs（4 个 emoji）、分组计数 94 ns、6 肤色族 2.06 µs、
  26 肤色族 6.95 µs。

## 语义边界（0.3.2）

| 编号 | 描述 | 影响面 | 状态 |
| --- | --- | --- | --- |
| GAP-7 | **入口不一致**：`get("❤")` 命中完全限定记录 `❤️`（glyph_index 含上游的"最小限定键"），而 `extract("a❤b")` 返回 `[]`——extract 用记录 glyph 自建索引，只认完全限定形态 | 文本提取；把库当"字符串里找 emoji"用时 | **0.3.1 锁现状并披露**（提取按"具体 glyph"返回是 0.3.0 的既定语义）；0.4.0 评估是否对 extract 做 VS16 归一化回退（需权衡多一次骨架匹配的开销与"提取到的片段能否原样塞回 get"的可逆性）。台账见 `docs/defect-ledger.md` D-03，回归见 `extract_test.mbt`「D-03」用例 |
| GAP-8 | ~~`get_by_name` 大小写敏感而 `search` 不敏感~~ | 按名字查 | **0.3.2 已关闭**：精确命中仍走 O(1) 哈希；未命中回退到「小写 + `_`/`-`→空格」的归一化哈希，`get_by_shortcode` 同样补大小写回退。回归见 `emoji_test.mbt`「大小写/分隔符宽容回退」与 `search_index_wbtest.mbt` 的唯一性不变量 |

## API 边界（0.3.2）

- `Emoji` 字段仍私有：只能通过 getter（`name` / `group` / `shortcodes` / `emoji_version` /
  `unicode_version`）读取；不承诺内部索引字段（`base_idx` / `variant_n` / `tone_idx`）。
- `search` 不 trim：前导空格与全空格按子串语义处理（与 0.2.0 一致）。
- `extract` 采用最长匹配（窗口 ≤ 16 字符）；相邻 emoji 不重叠提取。
- `get_by_name` 大小写敏感（与 0.2.0 一致）；`search` 大小写不敏感。