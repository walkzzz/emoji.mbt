# Changelog

本项目的所有显著变更记录于此文件。格式遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本遵循 [语义化版本 2.0.0](https://semver.org/spec/v2.0.0.html)。

## [Unreleased]

### Added

- **上游数据可复现**：vendor `emojis-0.9.1.crate`（128 KB，crates.io 原始 tarball）至 `.vendor/`，新增 `scripts/extract_upstream.mjs`（纯 Node，零依赖：gunzip + 手写 tar 解析）解包到 `data/upstream/`，crate sha256 钉在脚本内、`.vendor/manifest.json` 逐文件 sha256 校验
- CI 新增 job `data-repro`：`解包 → moon run data/gen.mbtx → moon fmt → git diff --exit-code`，数据表与生成器漂移即红
- `data/gen.mbtx` 缺上游输入时输出 `FATAL: 缺少上游输入 …  修复：node scripts/extract_upstream.mjs`，不再抛裸 `IOError`

### Changed

- `data/upstream/` 仍不入库（解包产物）；`.gitattributes` 对 `*.crate` 做二进制标记，防止换行转换破坏 sha256
- `scripts/local_ci.sh` 增加数据复现步骤；`docs/architecture.md` §3 补全「crate → 解包 → 生成」链路

## [0.3.2] - 2026-12-09

### Fixed

- **D-05 入口语义不一致**：`get_by_name` 走大小写敏感的名称哈希、`get_by_shortcode` 二分精确，而 `search` 走小写子串——`search "Grinning Face"` 有结果、`find "Grinning Face"` 却 `not found`。修复：`search_index.mbt` 新增 `normalize_name()`（`to_lower` + `_`/`-` → 空格）与惰性 `name_norm_hash()`；`get_by_name` 精确未命中时回退归一化哈希；`get_by_shortcode` 未命中时用小写重查
- **删除两处不可达去重分支**：`search_index.mbt` 建索引时的 `if !hash.contains(key)` 恒真——默认子集 1,923 条名称原始与归一化后均唯一（0 碰撞），改为直接赋值并新增「名称唯一性不变量」测试守住前提（变异 M29 由此从等价变异恢复为可击杀）

### Added

- 测试 121 → 125：`get_by_name` 大小写/分隔符宽容回退、`get_by_shortcode` 大小写不敏感回退、`normalize_name` 单测、名称唯一性不变量、CLI `find` 与 `search` 语义对齐
- 变异矩阵 46 → 50 点（M47 normalize 去 `_`/`-` 折叠、M48 normalize 去小写、M49 短码回退比较原串、M50 get_by_name 去回退），100% 击杀

### Changed

- 覆盖率核心 99.6%（267/268）→ **99.7%**（289/290），库 97.1%（332/342）→ **97.3%**（354/364）；变更覆盖 16/16

## [0.3.1] - 2026-12-09

### Fixed

- **D-01 数据缺陷**：24 条「同肤色双人 ❤ 序列」的 `glyph_index` 键错配（如 `👨🏼‍❤‍👨🏼` 指向 `👨🏼‍❤️‍👨🏻`）。根因在上游 `emojis 0.9.1` 的离线对角线 +1 偏移；`data/gen.mbtx` 增加去 VS16 的骨架重映射（修复 24 条，保留 12 条截断键）
- **D-02 生成器漂移**：`data/gen.mbtx` 输出的表类型由 `Array[Int]` 改为 `Array[Int32]`，重新生成后与入库数据逐字节一致（生成可复现）
- 随机 API 的 `limit=c-1` off-by-one 与 `extract` 窗口边界由新用例锁定

### Added

- 全量 oracle 白盒集（`oracle_wbtest.mbt`，19 条）：5,399 个 glyph 键、1,913 个短码、3,963 条记录提取、332 族 × 26 肤色、版本映射与默认子集双向一致
- `scripts/metrics.mjs`：状态向量 S(t)=(p, cΔ, d, e, τ, tfb, f) 采集与门禁（通过率 100% / 核心 ≥95% / 库 ≥90% / 变更覆盖 ≥80% / Flaky=0）
- `scripts/check_ledger.mjs`：缺陷台账 D-xx ↔ 回归证据双向校验
- `docs/test-strategy.md`（四层 L1-L4 + 双环 + 七定律对照 + 豁免表）、`docs/defect-ledger.md`（D-01…D-04）

### Changed

- 测试 99 → 121；覆盖率核心 98%（265/268）→ 99.6%（267/268），库 96%（330/342）→ 97.1%（332/342）
- 变异矩阵 17 → 46 点，100% 击杀（`scripts/mutation_test.mbtx`，支持 `-- Mxx` 单点复跑）
- 适配 core 新命名：`Compare::{op_lt, op_le, op_ge, op_gt}` → `Compare::{lt, le, ge, gt}`（旧名在最新工具链下判为 deprecated，`--deny-warn` 会失败）；`.mbti` 同步更新
- CI：新增 `fmt` / `ledger` job；`coverage` 改用 `metrics.mjs --check`；`mutation` 由仅手动改为每日 02:00（UTC+8）夜间 + 手动；`pre-commit` 加 fmt/contract/test/ledger

## [0.3.0] - 2026-11-23

### Added

- 元数据 getter：`Emoji::name` / `group` / `shortcodes` / `emoji_version`；`Version::to_string`；`Group::count`（O(1)）
- 文本提取 `extract(text)`：最长匹配，支持肤色、ZWJ 序列与旗帜
- GitHub Pages 库首页 + 10 个浏览器导出 + 5 张演示卡（搜索/查询/肤色/提取/随机）
- `scripts/check_pages.mjs`（构建、导出、语义、页面结构、链接、口径）
- 立项文档：architecture / performance / comparison / assessment / proposal / migration / security

### Changed

- `get_by_name`：O(n) 线性 → O(1) 名称哈希（190 ns，大小写语义不变）
- `search`：预计算小写名称，214 µs → 130 µs（仍 O(n)，trigram 列 0.4.0）
- `Group::count`：530 µs → 94 ns（预计算 9 组计数）
- 测试 75 → 99；覆盖率核心 98%（265/268）/ 库 96%（330/342）；变异 13 → 17 全 KILLED
- `docs/known-gaps.md` 更新 GAP-4/5/6；README / AGENTS / roadmap 同步

## [0.2.0] - 未发布（工程增强批次）

### Added — 展示页与浏览器演示

- GitHub Pages 库首页（`docs/index.html`）：Hero emoji 墙、12 项能力、4 张浏览器内演示（名称搜索 / 精确查询 / 肤色变体 / 随机）、快速开始、API 表、质量指标与文档入口；深浅主题、文档跳转。
- `playground/` 导出层：6 个函数（版本、计数、搜索、查询、肤色、随机），结果以文本行跨 JS 边界，无后端。
- `scripts/check_pages.mjs`：55 项门禁（构建产物、导出、搜索/查询/肤色/随机语义、页面结构、文档链接、口径数字）。

### Added — 形式化验证

- `verify/` 包（`proof_enabled = true`）：5 个证明函数（WSL Ubuntu + Z3 4.8.12，`moon prove`）
  - `mid_point`：二分查找中点 ∈ [lo, hi]，规避 `lo + hi` 溢出（被 `binary_search` 真实调用）
  - `tone_selectable`：肤色序号可选域 0..25（被 `tone_from_idx` 真实调用）
  - `family_offset`：族内偏移 ∈ [base, base+n)（被 `with_skin_tone` 真实调用）
  - `version_ge`：`Version` 字典序比较语义（被 `iter_version_ge` 真实调用）
  - `in_default_subset`：默认肤色子集谓词（白盒数据不变量）

### Added — 测试矩阵

- 属性测试 `emoji_prop_wbtest.mbt`（quickcheck，固定 seed 2026-2032）：族结构不变量、肤色枚举往返、索引命中、区间过滤、Version 反对称
- 基准测试 `emoji_bench_test.mbt`（moon bench）：glyph/shortcode 查询、迭代、搜索、肤色展开
- CLI 白盒测试 `cmd/main/cli_wbtest.mbt`：`render_*` 纯函数全分支（ls/search/find/show/count/usage）
- `README.mbt.md` 全部代码块改为可执行 doctest（`mbt check`，随 `moon test` 运行）

### Added — 工程质量

- 覆盖率门槛脚本 `scripts/coverage_gate.mbtx`（核心 ≥ 95%、库 ≥ 90%，硬门禁）
- 变异测试脚本 `scripts/mutation_test.mbtx`（13 变异点，击杀率 100% 为回归红线）
- GitHub Actions CI 七 job：四目标 deny-warn / `.mbti` 契约漂移 / `moon prove` / native 三平台矩阵 / 便携三目标 / 覆盖率门槛 / 手动变异
- Release 工作流（手动 `RELEASE` 确认 + dry-run + publish）
- 本地门禁 `scripts/local_ci.sh`（与 CI jobs 对齐，`--quick` 跳过变异）
- `examples/tour` 可运行功能巡览示例
- 社区文件：CHANGELOG / CONTRIBUTING / SECURITY / CODE_OF_CONDUCT / THIRD_PARTY_NOTICES / issue 与 PR 模板
- `.mbti` 契约入库并纳入 drift 门禁

### Changed — 性能

- `iter()` 改为惰性迭代（不再每次分配 1923 元素数组），`Group::emojis()` 同步受益
- `binary_search` 中点改为 `lo + (hi - lo) / 2`，规避 Int32 溢出

### Docs

- `docs/TEST_REPORT.md`（测试矩阵/覆盖率/变异/基准/形式化实测）
- `docs/GATE_REPORT.md`（上游库质量门禁：一票否决 V1-V7 + 11 维度评分）
- `docs/known-gaps.md`（真话台账）
- 双 README 更新（测试数、覆盖率、变异、CI badge、示例）

## [0.1.0] - 2026-11-17

首个公开发布版本。API 对齐 Rust `emojis` 0.9.1（Unicode 18.0）。

- 新增：核心 API——`iter` / `get`（FE0F 容忍）/ `get_by_shortcode` / `count`，`Emoji` 元数据（`name` / `group` / `emoji_version` / `unicode_version()` / `skin_tone()` / `skin_tones()` / `with_skin_tone()` / `shortcode()` / `shortcodes` / `utf8_bytes()` / `to_string()`）
- 新增：`Group`（9 变体，`iter` / `emojis` / `to_string`）与 `SkinTone`（26 变体，顺序编号与上游一致）
- 新增：`Version`（`new` 构造 + `Compare` 比较）
- 新增（`@since 0.1.0 moonbit` 增值 API）：`get_by_name` / `search` / `random` / `random_with`（chacha8 可复现）/ `iter_version_ge` / `Group::to_string` / `SkinTone::to_string`
- 新增：数据管线 `data/gen.mbtx`（单一事实源：上游 `src/gen/*.rs`，3963 emojis / 5399 glyph keys / 1913 shortcodes / 9 版本映射 / default_idxs）
- 新增：CLI `cmd/main`（`ls` / `search` / `find` / `show` / `count`）
- 新增：双语文档（可执行 doctest）、`docs/api_reference.md`、`docs/api_map.md`、rules/roadmap
- 质量：四目标（native/wasm-gc/js/wasm）`moon check --deny-warn` 零警告；32 项测试（黑盒+白盒+数据一致性不变量）四目标全过；质量门禁 94/100 优秀

## 数据来源与许可

- API 设计移植自 [emojis](https://github.com/rossmacarthur/emojis) 0.9.1（MIT OR Apache-2.0）
- Emoji 数据派生自 Unicode 18.0 emoji 数据（Unicode License v3）与 [gemoji](https://github.com/github/gemoji) v4.1.0（MIT）