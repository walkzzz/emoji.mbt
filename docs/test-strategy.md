# emoji.mbt 测试策略（四层 + 双环）

> 适用版本：0.3.1 起 · 依据：《测试系统理论》（TS）与上游库质量门禁
> 本文只写「怎么测、测到什么程度算过、红灯怎么反馈」，不重复 API 文档。
> 数字口径全部可在 `docs/metrics.json`（自动采集）与 `docs/TEST_REPORT.md`（人工报告）复核。

## 0. 一句话

emoji.mbt 是纯查表库：**正确性风险集中在数据表与索引的一致性**，性能风险在惰性索引与二分检索。测试系统的目标不是「证明没有 Bug」，而是把「数据/索引出错」这一不确定性压缩到可接受水平，并让每次缺陷都变成一条永久回归用例。

## 1. 系统定义

`TS = ⟨O, R, M, G, F, θ⟩`

| 要素 | 本项目对应物 |
| --- | --- |
| O 被测对象 | 根包（查询/肤色/分组/增值/提取）+ `data`（生成表）+ `verify`（形式化谓词）+ `cmd/main`（CLI）；四目标 native / js / wasm / wasm-gc |
| R 规则 | 本文件 §3 分层与准入准出；`AGENTS.md` 命令纪律；`docs/known-gaps.md` 边界 |
| M 度量 | `scripts/metrics.mjs`（p / cΔ / tfb / f）、`scripts/coverage_gate.mbtx`、`scripts/mutation_test.mbtx`、`moon test --outline` |
| G 门禁 | `.github/workflows/ci.yml` 各 job + `.githooks/pre-commit` + `scripts/check_ledger.mjs` |
| F 反馈 | `docs/defect-ledger.md`（缺陷 → 回归用例）、夜间变异与抖动巡检、阈值调参记录 |
| θ 策略 | 覆盖率阈值（核心 95% / 库 90%）、变更覆盖 80%、变异击杀 100%、Flaky 0 |

三条公理在本项目的落地：

- **A1 可观测**：先有 `metrics.mjs` 与覆盖率/变异数据，再谈门禁；不接受「测试很多」这种描述。
- **A2 不完备**：全量 oracle + 变异测试互补。覆盖率高只说明代码被执行，不说明断言有效（L3）。
- **A3 闭合**：每个缺陷必须进 `docs/defect-ledger.md` 并绑定 `D-xx` 测试；`check_ledger.mjs` 双向校验，缺一环即 CI 红。

## 2. 双环

| 环 | 周期 | 内容 | 本项目载体 |
| --- | --- | --- | --- |
| 内环（质量控制） | 每次提交 / PR，分钟级 | fmt → check（四目标）→ `.mbti` 漂移 → test（四目标）→ 覆盖率 → 变更覆盖 | `ci.yml` 的 `fmt`/`check`/`contract`/`test-*`/`coverage`；`scripts/local_ci.sh` |
| 外环（价值校准） | 每日 / 每周 | 变异矩阵、Flaky 巡检、缺陷台账复盘、阈值调整 | `ci.yml` 的 `mutation`（schedule）、`metrics.mjs --repeat`、`docs/defect-ledger.md` |

稳定条件：内环必须显著快于外环。内环单次全量（native 121 用例 + 覆盖率）实测见 `docs/metrics.json` 的 `tfb_ms`；外环变异矩阵为分钟级（46 个变异点 × 一次全量测试），只在夜间/手动触发，不阻塞开发。

## 3. L1 规范层：分层与准入准出

| 层 | 文件 | 职责 | 用例数（0.3.1） |
| --- | --- | --- | --- |
| 黑盒契约 | `emoji_test.mbt` | 公开 API 的可见行为、上游示例、D-xx 回归 | 51 |
| 白盒不变量 | `emoji_wbtest.mbt` | 数据表结构、索引有序性、私有 `tone_from_idx` / `binary_search` | 24 |
| 全量 oracle | `oracle_wbtest.mbt` | 全表穷举：5399 glyph 键、1913 短码、3963 记录提取、332 族 × 26 肤色 | 19 |
| 属性测试 | `emoji_prop_wbtest.mbt` | quickcheck 固定种子，覆盖随机输入空间 | 9 |
| CLI | `cmd/main/cli_wbtest.mbt` | 渲染纯函数（`render_*`）逐命令断言 | 13 |
| 可执行文档 | `README.mbt.md` | doctest（`mbt check`） | 5 |
| 形式化 | `verify/` | `mid_point` / `tone_selectable` / `family_offset` / `version_ge` / `in_default_subset` 的 SMT 义务 | 5 goals |
| 变异 | `scripts/mutation_test.mbtx` | 对源码注入 46 个语义变异，要求 100% 击杀 | 46 |
| 基准 | `emoji_bench_test.mbt` | 11 项热路径基准（不计入 Total） | 11 |

**准入（PR 必须全绿）**

1. `moon fmt --check`（含脚本）；2. `moon check --deny-warn --target all`；3. `moon info` 后 `.mbti` 零漂移；4. 四目标 `moon test` 全绿；5. 核心覆盖 ≥95%、库覆盖 ≥90%；6. 变更覆盖率 ≥80%；7. `check_ledger.mjs` 通过。

**准出（发版）**

在上述基础上追加：8. 变异矩阵 100% 击杀（夜间已跑或手动 `moon run scripts/mutation_test.mbtx`）；9. `moon prove` 5 goals（WSL/CI）；10. 性能无回归（`moon bench` 对比 `docs/performance.md`）；11. `moon publish` 由维护者执行。

**豁免登记**（强度失配时的唯一合法出口，必须有到期日）

| 豁免项 | 原因 | 到期 |
| --- | --- | --- |
| `cmd/main/main.mbt` 的 `main` 入口 9 行未覆盖 | 只做 argv 与 stdout，渲染逻辑已 100% 白盒覆盖 | 0.4.0 前评估拆 `run(args) -> String` |
| `extra.mbt` 的 `random()` 系统随机源分支 3 行 | 测试走 `random_with(seeded)` 可复现路径 | 长期（数据恒定 1923 条，空集分支不可达） |
| `playground/` 与 `examples/` 不纳入覆盖率 | 演示代码，另有 `check_pages.mjs` 门禁 | 长期 |

## 4. L2 观测层：状态向量

`S(t) = (p, cΔ, d, e, τ, tfb, f)`

| 分量 | 采集方式 | 0.3.1 基线 | 门禁 |
| --- | --- | --- | --- |
| p 通过率 | `moon test --target native` | 121/121 | 100% |
| cΔ 变更覆盖 | `metrics.mjs`：cobertura 行命中 ∩ `git diff` 变更行 | 见 `docs/metrics.json` | ≥80% |
| d 缺陷密度 | 台账 D-xx / 千行 | 见台账（本库缺陷集中在数据层） | 趋势不升 |
| e 逃逸率 | 下游 issue / 上游数据 errata 回流 | 本库无线上遥测；以「上游 errata 是否被本地 oracle 提前捕获」为代理 | 新增逃逸必须补 oracle |
| τ MTTR | 台账发现→修复的提交间隔 | 见台账 | 记录趋势 |
| tfb 反馈时长 | `metrics.mjs` 全量覆盖率测试墙钟 | 见 `docs/metrics.json` | 记录趋势，>5 min 告警 |
| f 不稳定率 | 同一套用例重复 N 次（默认 2） | 0 | 0 |

采集命令：`node scripts/metrics.mjs`（写 `docs/metrics.json` + `docs/metrics.md`）；CI 里用 `--check` 直接当门禁。

## 5. L3 门禁层

| Job | 判据 | 强度 | 失败后果 |
| --- | --- | --- | --- |
| `fmt` | `moon fmt --check` | 阻断 | 格式漂移不得合并 |
| `check` | `moon check --deny-warn --target all` | 阻断 | 四目标零警告 |
| `contract` | `moon info` 后 `git diff --exit-code` | 阻断 | 公共契约变更必须显式提交 |
| `test-native` | 三 OS × `moon test --target native` | 阻断 | 平台差异立即暴露 |
| `test-portable` | js / wasm / wasm-gc | 阻断 | 便携目标不得回退 |
| `coverage` | `metrics.mjs --check`（核心/库/变更覆盖/Flaky） | 阻断 | 新增代码不得零覆盖 |
| `mutation` | 46 变异点 100% 击杀 | 夜间阻断（不阻塞 PR） | 测试有效性下降 |
| `ledger` | `check_ledger.mjs` | 阻断（秒级） | 缺陷不得无回归用例 |
| `prove` | `moon prove` 5 goals | 阻断 | 形式化义务不得破 |

渐进原则（L4 定律）：先告警后阻断；任何豁免必须写进 §3 豁免表并带到期日，禁止口头豁免。

## 6. L4 反馈层

1. **缺陷 → 用例**：台账每条 `fixed` 必须被 `*_test.mbt`/`*_wbtest.mbt` 中的 `D-xx` 引用（`check_ledger.mjs` 双向校验）。
2. **逃逸 → oracle**：上游数据 errata / 下游报错若未被现有 oracle 捕获，先补全量断言再修数据。
3. **变异存活 → 补断言**：存活变异视为「测试有效性缺陷」，处理顺序为「补断言 > 删除等价变异（需写明等价理由）」。
4. **阈值调参**：内环连续 4 周 0 回滚且 cΔ ≥95% 时，才考虑提高阈值；反之先降阈值保信号可信（L5）。

## 7. 七定律对照（本项目证据）

| 定律 | 本项目表现 | 对策 |
| --- | --- | --- |
| L1 反馈延迟 | 全量 native + 覆盖率 = 秒级；四目标 + 变异 = 分钟级 | 变异留在夜间，内环只跑必要项 |
| L2 分层经济 | 单测为主（121），无 E2E 依赖；CLI 用纯函数白盒 | 不引入重型集成层 |
| L3 覆盖必要不充分 | 覆盖率 98% 仍存在 24 条索引错配（D-01） | 全量 oracle + 46 变异点互补 |
| L4 门禁适配 | 变异曾只在 `workflow_dispatch`，等于无门禁（D-04） | 夜间 schedule + 发版前强制 |
| L5 信噪比 | 无 Flaky；属性测试固定种子 | `metrics.mjs` 重复运行监测 f |
| L6 逃逸守恒 | 上游 errata 是主要逃逸源 | 用骨架不变量把「数据错配」变成可枚举断言 |
| L7 闭环增值 | D-01 修复后新增 1 条回归 + 19 条全量 oracle；巡检又补 2 条边界（随机全范围、D-03 入口差异） | 缺陷即资产，回归集单调增长 |

## 8. 失效模式自查

| 失效模式 | 本项目症状（若有） | 处置 |
| --- | --- | --- |
| 反馈断裂 | 文档数字与实测漂移（历史 99 用例口径） | `metrics.json` 自动生成，文档引用它 |
| 结构倒挂 | 无 E2E，不存在倒挂 | — |
| 门禁虚设 | D-04：变异 job 仅手动 | 已改夜间 + 发版强制 |
| 指标操纵 | 只看覆盖率会漏「数据错配」 | 变异 + oracle + 台账三线 |
| 噪声淹没 | 无 Flaky；四目标告警为 0 | 保持 0 容忍 |
| 局部最优 | 单测全绿但索引错配（D-01） | 全表 oracle 覆盖跨记录一致性 |

## 9. 成熟度

当前：**L3 度量型 → L4 闭环型过渡**。已具备：四层齐全、cΔ 与 tfb 自动采集、缺陷台账 + 双向校验、夜间变异。
未达 L4：逃逸率无真实线上数据（库形态决定），阈值尚未由逃逸率动态驱动；`docs/metrics.json` 需连续多版本积累趋势后才能做自适应调参。

## 10. 命令

```bash
moon fmt --check                         # 格式门禁
moon check --deny-warn --target all      # 四目标零警告
moon test --target native                # 全量 121 用例
node scripts/metrics.mjs --check         # 状态向量 + 变更覆盖 + Flaky 门禁
moon run scripts/coverage_gate.mbtx      # 核心 95% / 库 90%
moon run scripts/mutation_test.mbtx      # 46 变异点，100% 击杀（慢）
node scripts/check_ledger.mjs            # 缺陷台账闭环
node scripts/check_pages.mjs             # 展示页门禁
bash scripts/local_ci.sh --quick         # 本地内环（跳过变异）
```