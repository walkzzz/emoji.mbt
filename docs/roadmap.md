# walkzzz/emoji.mbt 迭代路线图

> 上游：Rust `emojis` 0.9.1（Unicode 18.0）→ MoonBit 纯移植，四目标
> API 对齐地图：`docs/api_map.md`（S0 产出，单一权威）
> 质量证据：`docs/TEST_REPORT.md` / `docs/GATE_REPORT.md` / `docs/known-gaps.md`

## Sprint 总览

| Sprint | 内容 | 状态 | commit |
|--------|------|------|--------|
| S0 | API 盘点：0.9.1 源码实证 + 标准库探针 + 数据管线定案 | ✅ 完成 2026-11-17 | （文档提交） |
| S1 | 骨架：目录改名、moon.mod 元数据、rules.md、roadmap | ✅ 完成 2026-11-17 | 277a5a2 |
| S2 | 数据管线：gen.mbtx 解析 gen.rs → data 静态表 + 一致性测试 | ✅ 完成 2026-11-17 | 46e155d |
| S3 | 核心 API：Emoji/iter/get/get_by_shortcode + 索引 | ✅ 完成 2026-11-17 | d07fa6f |
| S4 | 分组与皮肤：Group::iter/emojis、skin_tone/skin_tones/with_skin_tone | ✅ 完成 2026-11-17 | d07fa6f |
| S5 | 增值 API：count/random/search/get_by_name、Version 比较与过滤 | ✅ 完成 2026-11-17 | f7901dd |
| S6 | CLI：cmd/main（ls/search/find/show/count） | ✅ 完成 2026-11-17 | a5f2a1c |
| S7 | 文档与验证：README.mbt.md 可执行文档、api_reference、（可选）moon prove | ✅ 完成 2026-11-17 | 8e14fee |
| S8 | 发布：Warning 终审 → 质量门禁三步 → 发布 7 步 → moon publish | ✅ 完成 2026-11-17 | a68449d（tag v0.1.0） |
| S9 | 工程增强（按 gbz185 标准）：verify 形式化、属性/基准/CLI 测试、覆盖率门槛、变异矩阵、CI/发布工作流、社区文件、示例、文档收口 | ✅ 完成 2026-11-20 | 2093b82 |
| S10 | 0.3.0：getter/名称哈希/文本提取/分组计数、Pages 库首页与 10 导出演示、架构/性能/对比/自评/提案/迁移/安全文档 | ✅ 完成 2026-11-23 | 待提交 |

## 发布记录

- **0.1.0 已发布至 mooncakes.io**（2026-11-17）：`moon publish` Server 200 OK；dry-run 预检 202 Accepted
- 安装：`moon add walkzzz/emoji.mbt`
- 质量门禁：PASS，94/100（优秀）；一票否决 0/7
- **0.2.0 待发布（由维护者亲自执行）**：工程增强批次（形式化 5 goals / 覆盖率 98% 核心 / 变异 13/13 / CI 七 job）；发布序列见 `docs/GATE_REPORT.md` §4
- **0.3.0 待发布**：99×4 测试 / 核心 98%、库 96% / 变异 17/17 / 名称哈希与文本提取 / Pages 在线演示 / 立项文档 7 篇

## S9 已交付（0.2.0 工程增强批次）

- **形式化**：`verify/` 包（proof_enabled）5 goals proved（WSL Ubuntu + Z3 4.8.12）——mid_point / tone_selectable / family_offset / version_ge 均接入实现（"已证明=已使用"），in_default_subset 作为数据不变量
- **测试矩阵**：属性测试（quickcheck，seed 2026-2032）、基准测试（moon bench 8 项）、CLI 白盒测试（12 项）、README doctest 可执行
- **覆盖率**：核心 98%（191/194）、库 95%（256/268）；`scripts/coverage_gate.mbtx` 硬门槛（核心 ≥ 95%、库 ≥ 90%）
- **变异**：`scripts/mutation_test.mbtx` 13 变异点全 KILLED（击杀率 100%）
- **CI**：check（四目标 deny-warn）/ contract（.mbti drift）/ prove（Z3）/ test-native（三平台矩阵）/ test-portable（三目标）/ coverage / mutation（手动）
- **发布**：release.yml（手动 `RELEASE` 确认 + dry-run + publish）
- **文档**：TEST_REPORT / GATE_REPORT / known-gaps / 双 README / CHANGELOG / CONTRIBUTING / SECURITY / CoC / THIRD_PARTY_NOTICES / issue+PR 模板
- **代码**：iter() 惰性化、二分中点溢出防护（`lo + (hi-lo)/2`）、CLI 渲染纯函数化

| S12 | 0.3.2：查询入口语义对齐（get_by_name 宽容回退 / get_by_shortcode 大小写）、删除不可达去重分支、50 点变异 | ✅ 完成 2026-12-09 | 9ebf9db~ |
| S11 | 0.3.1：测试系统化（四层 L1-L4 + 双环）、19 条全量 oracle、46 点变异、变更覆盖/Flaky/台账门禁、D-01/D-02 修复、CI 分层（fmt/ledger/nightly mutation） | ✅ 完成 2026-12-09 | 待提交 |

## S10 已交付（0.3.0）

- **API**：`Emoji::name` / `group` / `shortcodes` / `emoji_version` getter、`Version::to_string`、`Group::count`（O(1) 预计算）、`extract(text)`（最长匹配）
- **性能**：`get_by_name` O(n)→O(1)（190 ns）；`search` 预计算小写（130 µs）；`Group::count` 530 µs→94 ns
- **测试**：75 → 99（黑盒 48 / 白盒 24 / 属性 9 / CLI 13 / doctest 5）；覆盖率核心 98%（265/268）、库 96%（330/342）；变异 13 → 17 全 KILLED
- **展示**：GitHub Pages 库首页 + 10 个浏览器导出 + 5 张演示卡（搜索/查询/肤色/提取/随机）；`check_pages` 门禁
- **文档**：architecture / performance / comparison / assessment / proposal / migration / security + 现有文档回写

## 0.4.0 候选

- `search` trigram 倒排索引（需验证 wasm 初始化预算）
- 零分配迭代视图（当前每元素构造 `Emoji`）
- 类型化错误契约（`Option` 之外的分型原因）
- `gen.mbtx` 依赖隔离（把 async/x 从开发期脚本剥离为独立工具包）
- Unicode 版本升级脚本化

## 验收基线（每 Sprint）

```bash
moon check --deny-warn --target all   # 四目标零警告
moon test --target native             # 全量测试
moon test --target js                 # 便携目标
moon run scripts/coverage_gate.mbtx   # 覆盖率门槛
moon info && moon fmt                 # .mbti 契约 + 格式
```