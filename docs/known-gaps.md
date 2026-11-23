# 已知边界与缺口（真话台账）

> 维护者人工维护的诚实台账：记录已知缺口与平台边界，避免"宣传面与事实面漂移"。
> README 只描述能力；本文件描述边界。评审/集成前请先读此页。

## 平台与工具链

| 编号 | 描述 | 影响面 | 状态/规避 |
| --- | --- | --- | --- |
| GAP-1 | Windows 本地 `moon prove` 触发 moon 工具链 `\\?` mkdir 平台 bug（EACCES/EINVAL），证明目录创建失败；与 Z3 安装无关 | Windows 开发者本地跑 prove | **规避：WSL 通道**（moon 0.1.20261117 + Z3 4.8.12）5 goals proved 实测通过；CI prove 走 ubuntu runner。待 moon 工具链修复后关闭 |
| GAP-2 | `data/gen.mbtx`（数据生成器）依赖 `moonbitlang/async` + `moonbitlang/x` 的开发期文件/进程能力 | 开发期脚本 | 运行时库不引入这两个依赖；生成物已入库，普通使用者无需运行生成器 |
| GAP-3 | CLI 只做最小参数校验：未知命令回落到 usage，未知分组输出 `unknown group`，不做 flag/子参数解析 | `cmd/main` | 定位即演示与排查工具；生产集成应调用库 API |

## 性能边界

| 编号 | 描述 | 影响面 | 状态 |
| --- | --- | --- | --- |
| GAP-4 | `search(term)` 与 `get_by_name(name)` 为 O(n) 线性扫描（1923 项默认子集） | 高频搜索 | 实测 `search("face")` 约 214 µs、`get_by_name` 亚毫秒；如需倒排索引属 0.3.0 候选 |
| GAP-5 | `iter()` 已惰性化（不预分配 1923 元素），但每个元素仍按需构造 `Emoji` 结构（含短码数组引用） | 超高频迭代 | `iter().take(100)` 实测约 13.3 µs/100 项；如需要零分配视图属后续 API 设计议题 |

## 测试口径

- **75/75** 为 native 目标实测（2026-11-20；含黑盒 31 + 白盒 19 + 属性 7 + CLI 13 + doctest 5，按 `moon test` 计数口径）。
- js / wasm / wasm-gc 同样全绿（同一测试集；四目标 `moon check --deny-warn` 零警告）。
- 覆盖率实测：核心包（排除 CLI 与生成表）**98%**（191/194），库（含 CLI）**95%**（256/268）；门槛为核心 ≥ 95%、库 ≥ 90%。未覆盖 12 行：`extra.mbt` 2 行（系统随机源 + 不可达空集防御）、`cmd/main` 3 行（main 入口）、`examples/tour` 7 行（演示代码，不参与门槛）。
- 变异测试：13 变异点，击杀率 100%（`scripts/mutation_test.mbtx`）。
- 形式化：`moon prove`（WSL + Z3 4.8.12）**5 goals proved / 1 package**。
- 基准（native release，`moon bench`）：glyph 查询 291 ns、短码查询 257 ns、count 111 ns、`search` 214 µs、6 肤色族展开 1.89 µs、26 肤色族展开 7.67 µs。