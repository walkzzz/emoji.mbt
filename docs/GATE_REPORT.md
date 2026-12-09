# 上游库质量门禁报告

- 评审对象：walkzzz/emoji.mbt @ **0.3.1**（纯 MoonBit emoji 查询库，四目标，2026-12-09 复评）
- 门禁结论：**PASS（优秀 ≥85）**
- 一票否决：**0/7 命中**
- 评分：**95/100**（9 维门禁口径）
  - 契约稳定 18/20 | 单一职责 12/12 | 测试覆盖 12/12 | 依赖可控 10/10
  - 错误处理 8/10 | 文档完整 10/10 | 维护性 10/10 | 性能资源 8/8 | 低侵入扩展 7/8
- 定级：**优秀（≥85）—— 可作为公共依赖在应用中使用**
- 阻断项：无
- 依据：一票否决 V1-V7 / 9 维判定要点（upstream-library-quality-gate）
- 立项自评（11 维，含创新/合规）：**96/100**，见 `docs/assessment.md`

> 0.3.0 → 0.3.1 的加分点：维护性 9 → 10。触发原因是"门禁可执行化"——变异矩阵从仅手动改为夜间 schedule + 发版强制，覆盖率 job 改为 `metrics.mjs --check`（含变更覆盖 ≥80% 与 Flaky=0），缺陷台账由 `check_ledger.mjs` 双向校验；质量门禁不再依赖人工记忆。

## 1. Step 1 一票否决筛查（V1-V7）

| # | 检查项 | 结果 | 证据 |
| --- | --- | --- | --- |
| V1 | 小版本破坏性变更 | **否** | 0.3.0 → 0.3.1 不改公开签名；`.mbti` 零漂移（`moon info` + CI `contract` job）；数据层 D-01 修复只纠正错误映射 |
| V2 | 静默吞异常 | **否** | 查询 API 用 `Option`；CLI 对未知命令/分组输出明确信息；无裸 abort、无吞错 |
| V3 | 已知高危漏洞 | **否** | 纯查表、零 FFI；运行时零 mooncakes 依赖；CLI 只读 argv |
| V4 | 强侵入全局环境 | **否** | 纯函数库；惰性索引缓存只读语义 |
| V5 | 无任何测试保障 | **否** | **121/121 × 四目标**；核心 **99.6%**（267/268）/ 库 **97.1%**（332/342）；变更覆盖 66/66；**变异 46/46**；5 goals proved；Flaky 0/2 |
| V6 | 无任何可用文档 | **否** | 双 README、可执行 doctest、API 参考、架构/性能/对比/迁移/安全/自评/提案、测试报告、测试策略、缺陷台账、known-gaps |
| V7 | 长期无人维护 | **否** | 活跃维护；CI 7 job + release workflow + pre-commit 门禁 |

## 2. Step 2 9 维度评分

| 维度 | 权重 | 档位 | 得分 | 判定依据 |
| --- | --- | --- | --- | --- |
| 契约稳定与向后兼容 | 20 | 优 0.9 | **18** | 0.1→0.2→0.3→0.3.1 无删除/改签名；`.mbti` 契约 + CI drift；**未到满分**：无跨大版本演进实证 |
| 单一职责与边界清晰 | 12 | 优 1.0 | **12** | 一句话可述；根包/data/verify/cmd/examples/playground 分层；运行时零第三方依赖 |
| 测试覆盖与质量保障 | 12 | 优 1.0 | **12** | 121 用例（黑盒 51/白盒 24/oracle 19/属性 9/CLI 13/doctest 5）× 四目标；四层测试系统；46 变异；5 goals |
| 依赖可控性 | 10 | 优 1.0 | **10** | 运行时仅 core；async/x 隔离在开发期生成器（GAP-2） |
| 错误处理与故障隔离 | 10 | 良 0.8 | **8** | `Option` 语义清晰；**未到优**：无类型化 `suberror` |
| 文档完整性与易用性 | 10 | 优 1.0 | **10** | 双 README + 10 篇设计/流程文档 + API + known-gaps + 可运行示例 |
| 维护性与生命周期 | 10 | 优 1.0 | **10** | CI 7 job（fmt/check/contract/ledger/prove/test×5/coverage/nightly mutation）+ release 门禁 + pre-commit + 缺陷台账 |
| 性能与资源占用 | 8 | 优 1.0 | **8** | glyph 340 ns / 名称 190 ns / search 130 µs / extract 69 µs / 分组 94 ns；边界披露 |
| 低侵入与可扩展性 | 8 | 良 0.9 | **7** | 无全局污染；`Emoji` 刻意无外部构造；**未到优**：无 trait 扩展点 |
| **合计** | | | **95/100** | |

## 3. Step 3 定级与判定

**优秀（≥85）→ PASS**。整改项（可选，非阻断）：

| # | 整改项 | 期限 | 对应维度 |
| --- | --- | --- | --- |
| 1 | `search` trigram 倒排索引（O(n)，130 µs） | 0.4.0 | 性能边界（GAP-4） |
| 2 | 零分配迭代视图（100 项 18.8 µs） | 0.4.0 | 性能边界（GAP-5） |
| 3 | 类型化错误契约 | 0.4.0 | 错误处理 8/10 |
| 4 | `extract` 未限定序列归一化（D-03 / GAP-7） | 0.4.0 | 语义边界 |
| 5 | ~~`data/upstream/` 入库以让 CI 复现生成器~~ | **已完成（2026-12-09）** | 改为 vendor crate + `scripts/extract_upstream.mjs` + CI job `data-repro`，实测零差异（GAP-10） |

## 4. 发布前流水线状态（mooncakes 发布场景）

| 步骤 | 状态 |
| --- | --- |
| 1. 全量自动化测试 | ✅ 121/121 × 四目标 |
| 2. 代码质量门禁 | ✅ 本报告 PASS（95/100） |
| 3. 产物构建与校验 | ✅ `moon publish --dry-run`（每次发版前复跑） |
| 4. 版本号与变更日志 | ✅ `moon.mod` 0.3.1 + CHANGELOG 0.3.1 |
| 5. 版本标签 | ⬜ 待打 v0.3.1 |
| 6. 正式发布 | ⬜ **由 walkzzz 亲自执行**（既定约定） |
| 7. 版本文档更新 | ⬜ 发布后同步 mooncakes.io/docs |

## 5. 测试手段清单

| 手段 | 落点 | 状态 |
| --- | --- | --- |
| 黑盒契约 | `emoji_test.mbt` + api/search/extract（51） | ✅ |
| 白盒边界/数据不变量 | `emoji_wbtest.mbt` + `search_index_wbtest.mbt`（24） | ✅ |
| 全量 oracle | `oracle_wbtest.mbt`（19，覆盖 3,963 记录 / 5,399 键 / 332 族） | ✅ |
| 属性测试 | `emoji_prop_wbtest.mbt`（9，seed 2026-2034） | ✅ |
| CLI 渲染 | `cmd/main/cli_wbtest.mbt`（13） | ✅ |
| doctest | `README.mbt.md`（5） | ✅ |
| 覆盖率 | `scripts/metrics.mjs` / `coverage_gate.mbtx` | ✅ |
| 变异 | `scripts/mutation_test.mbtx`（46/46） | ✅ |
| 形式化 | `moon prove`（WSL + Z3，5 goals） | ✅ |
| 展示页 | `scripts/check_pages.mjs`（66 项） | ✅ |
| 台账 | `scripts/check_ledger.mjs`（D-xx 双向） | ✅ |

## 6. 结论

0.3.1 在不改 API 的前提下，把"质量证据"从人工维护升级为**可执行闭环**：观测自动产出（`metrics.json`）、门禁可失败（覆盖率/变更覆盖/Flaky/变异/台账）、缺陷必回归（D-01 → 回归用例 + 全量 oracle）、慢检查降频而不删除（夜间变异）。建议维持当前定级，发布 0.3.1。
