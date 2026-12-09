# walkzzz/emoji.mbt 测试报告（CRAP / 变异 / 基准 / 形式化 / 四层测试系统）

> 日期：2026-12-09 · 负责人：walkzzz · 范围：walkzzz/emoji.mbt **0.3.1**
> 工具：`moon fmt --check` / `moon check --deny-warn --target all` / `moon test`（四目标）/ `moon coverage` / `moon bench` / `moon prove`（WSL + Z3）/ `scripts/*.mbtx` / `scripts/*.mjs`
> 方法论：《测试系统理论》四层（L1 规范 / L2 观测 / L3 门禁 / L4 反馈）+ 双环耦合，落地口径见 `docs/test-strategy.md`。

## 0. 摘要（本轮实测）

| 状态量 | 值 | 门槛 | 结论 |
| --- | --- | --- | --- |
| p 通过率（native） | **121/121** | 100% | PASS |
| p（js / wasm / wasm-gc） | **121/121** × 3 | 100% | PASS |
| 核心覆盖率 | **267/268 = 99.6%** | ≥95% | PASS |
| 库覆盖率（含 CLI） | **332/342 = 97.1%** | ≥90% | PASS |
| cΔ 变更覆盖率（0.3.0 变更基线 `HEAD~1`） | **66/66 = 100%** | ≥80% | PASS |
| f 抖动率 | **0 / 2 次重复** | 0 | PASS |
| tfb 内环反馈时延 | **467–768 ms**（热缓存 native，含覆盖率采集；3 次取最小） | 秒级 | PASS |
| 变异击杀 | **46/46 = 100%** | 100% | PASS |
| 形式化 | **5 goals proved / 1 package** | 全绿 | PASS |
| 缺陷台账 | D-01/D-02/D-04 fixed，D-03 open（已披露） | 闭环 | PASS |

复现：`node scripts/metrics.mjs --repeat 2 --base HEAD~1`（输出 `docs/metrics.json` / `docs/metrics.md`）。

## 1. 测试矩阵总览

| 层 | 手段 | 文件 | 用例数 | 状态 |
| --- | --- | --- | --- | --- |
| 黑盒契约 | 查询/分组/肤色/增值 API/getter/索引/extract | `emoji_test.mbt`(33) + `api_extra_test.mbt`(6) + `search_index_test.mbt`(6) + `extract_test.mbt`(6) | **51** | ✅ |
| 白盒不变量 | 数据表结构/索引有序性/私有函数 | `emoji_wbtest.mbt`(19) + `search_index_wbtest.mbt`(5) | **24** | ✅ |
| 全量 oracle | 全表穷举 + 跨记录一致性 | `oracle_wbtest.mbt` | **19** | ✅ |
| 属性测试 | quickcheck（seed 2026-2034） | `emoji_prop_wbtest.mbt` | **9** | ✅ |
| CLI 渲染白盒 | `render_*` 逐命令 | `cmd/main/cli_wbtest.mbt` | **13** | ✅ |
| 可执行 doctest | README 示例（`mbt check`） | `README.mbt.md` | **5** | ✅ |
| **合计** | | | **121** | **121/121** |

补充：

- `emoji_bench_test.mbt`：11 项基准（不计入 Total，见 §4）。
- 四目标：native / js / wasm / wasm-gc 各 **121/121**；`moon check --deny-warn --target all` 零警告；`moon fmt --check` 干净。
- 全量 oracle 覆盖的规模：5,399 个 glyph 索引键、1,913 个短码、3,963 条记录（单条与混排提取）、332 个肤色族 × 26 序号、1,923 条默认子集名称、9 个分组计数、12 个版本阈值、9 条版本映射。
- 新增（0.3.1）：`regression D-01`（24 条错配的显式对照）、随机 API 全范围可达性（6 万次抽样断言末位默认记录可达，用于击杀 `limit=c-1`）、`D-03` 入口差异锁定。

## 2. 覆盖率与 CRAP

采集：`moon test --target native --enable-coverage` + `moon coverage report`（`scripts/metrics.mjs` 自动分桶）。

| 范围 | 覆盖 / 总行 | 覆盖率 | 门槛 |
| --- | --- | --- | --- |
| 核心（根包 + `verify`，排除 CLI / 生成表 / 示例 / playground） | **267 / 268** | **99.6%** | ≥95% ✅ |
| 库（核心 + `cmd/main`） | **332 / 342** | **97.1%** | ≥90% ✅ |

逐文件（0.3.1 实测）：

| 文件 | 覆盖/总 | 说明 |
| --- | --- | --- |
| `skin.mbt` | 103/103 | 肤色枚举与族展开 |
| `search_index.mbt` | 30/30 | 预计算名称 + 名称哈希 |
| `group.mbt` | 27/27 | 分组映射与过滤 |
| `extract.mbt` | 26/26 | 最长匹配提取 |
| `api_extra.mbt` | 26/26 | getter / 分组计数 |
| `query.mbt` | 18/18 | 二分检索 |
| `emoji.mbt` | 15/15 | 门面 / 迭代 |
| `extra.mbt` | **17/18** | 未覆盖 1 行：`random()` 系统随机源分支（测试走 `random_with(seeded)`）；空集防御分支因数据恒为 1,923 条不可达 |
| `verify/core.mbt` | 5/5 | 形式化谓词被真实调用 |
| `cmd/main/main.mbt` | **65/74** | 未覆盖 9 行：`main` 入口 argv/stdout；`render_*` 已被 13 项白盒覆盖 |

未计入门槛：`data/*.mbt`（生成表，0 可执行行）、`examples/tour`(0/24)、`playground`(0/91) —— 豁免理由见 `docs/test-strategy.md` §3.3。

**CRAP**：`CRAP = comp² × (1 − cov)³ + comp`；核心 cov = 99.6% → (1−cov)³ ≈ 6×10⁻⁸。
`binary_search`(comp 4)、`unicode_version`(4)、`search`(3)、`extract`(3)、`get_by_name`(2)、`skin_tones`/`with_skin_tone`(3) 的 CRAP 全部 ≈ comp（< 5），无高风险函数。

## 3. 变异测试（`scripts/mutation_test.mbtx`，46 点）

机制：每个变异点要求 `old_sub` 在目标文件中**恰好出现 1 次**（否则 ERROR，防止静默失配）；注入 → 跑全量 native 测试 → 捕获首个 `FAILED` 行 → `git checkout` 复原；`survived > 0 || errors > 0` 即失败退出。支持 `-- Mxx` 单点复跑。

| ID | 文件 | 领域 | 变异 | 结果 |
| --- | --- | --- | --- | --- |
| M01 | `query.mbt` | 二分检索 | binary search comparison reversed | **KILLED** |
| M02 | `query.mbt` | 二分检索 | binary search upper boundary loosened | **KILLED** |
| M03 | `query.mbt` | 二分检索 | binary search lower bound skips a slot | **KILLED** |
| M04 | `query.mbt` | 二分检索 | binary search initial hi off by one | **KILLED** |
| M05 | `query.mbt` | 二分检索 | binary search upper bound shrinks by two | **KILLED** |
| M06 | `query.mbt` | 二分检索 | binary search returns first record on hit | **KILLED** |
| M07 | `query.mbt` | 二分检索 | binary search equality test inverted | **KILLED** |
| M08 | `emoji.mbt` | 门面/版本 | emoji→unicode version mapping loosened | **KILLED** |
| M09 | `emoji.mbt` | 门面/版本 | emoji→unicode version conjunction weakened | **KILLED** |
| M10 | `emoji.mbt` | 门面/版本 | unicode version fields swapped | **KILLED** |
| M11 | `emoji.mbt` | 门面/版本 | emoji version fields swapped | **KILLED** |
| M12 | `emoji.mbt` | 门面/版本 | all emojis reported in group 0 | **KILLED** |
| M13 | `emoji.mbt` | 门面/版本 | glyph field reads names column | **KILLED** |
| M14 | `emoji.mbt` | 门面/版本 | count off by one | **KILLED** |
| M15 | `emoji.mbt` | 门面/版本 | utf8_bytes returns empty | **KILLED** |
| M16 | `verify/core.mbt` | 形式化谓词 | skin tone selectable upper bound widened | **KILLED** |
| M17 | `skin.mbt` | 肤色 | with_skin_tone family bound loosened | **KILLED** |
| M18 | `skin.mbt` | 肤色 | skin_tones drops the last variant | **KILLED** |
| M19 | `skin.mbt` | 肤色 | primary shortcode picks the last one | **KILLED** |
| M20 | `skin.mbt` | 肤色 | empty shortcode guard disabled | **KILLED** |
| M21 | `skin.mbt` | 肤色 | tone index 0 mapped to Light | **KILLED** |
| M22 | `skin.mbt` | 肤色 | Dark tone index shifted | **KILLED** |
| M23 | `group.mbt` | 分组 | group index fallback mapped to Symbols | **KILLED** |
| M24 | `group.mbt` | 分组 | group filter inverted | **KILLED** |
| M25 | `group.mbt` | 分组 | group index 7 remapped | **KILLED** |
| M26 | `extra.mbt` | 增值 API | version filter operands swapped | **KILLED** |
| M27 | `extra.mbt` | 增值 API | empty-table guard inverted (always None) | **KILLED** |
| M28 | `extra.mbt` | 增值 API | random upper bound shrunk | **KILLED** |
| M29 | `search_index.mbt` | 搜索/名称索引 | name hash dedup inverted | **KILLED** |
| M30 | `search_index.mbt` | 搜索/名称索引 | search case folding disabled | **KILLED** |
| M31 | `search_index.mbt` | 搜索/名称索引 | empty-term fast path inverted | **KILLED** |
| M32 | `search_index.mbt` | 搜索/名称索引 | search reads name by subset position instead of record index | **KILLED** |
| M33 | `search_index.mbt` | 搜索/名称索引 | search returns record by subset position | **KILLED** |
| M34 | `extract.mbt` | 文本提取 | extract window shortened to 8 | **KILLED** |
| M35 | `extract.mbt` | 文本提取 | extract window comparison inverted | **KILLED** |
| M36 | `extract.mbt` | 文本提取 | extract candidate truncates to one char | **KILLED** |
| M37 | `extract.mbt` | 文本提取 | extract backtrack skips a length | **KILLED** |
| M38 | `extract.mbt` | 文本提取 | extract advance ignores matched length | **KILLED** |
| M39 | `api_extra.mbt` | getter/计数 | group count double-counts each emoji | **KILLED** |
| M40 | `api_extra.mbt` | getter/计数 | shortcodes returns internal array (no copy) | **KILLED** |
| M41 | `api_extra.mbt` | getter/计数 | version string fields swapped | **KILLED** |
| M42 | `api_extra.mbt` | getter/计数 | group count cache never initialized | **KILLED** |
| M43 | `api_extra.mbt` | getter/计数 | all group counts accumulated into group 0 | **KILLED** |
| M44 | `verify/core.mbt` | 形式化谓词 | version_ge drops equality on minor | **KILLED** |
| M45 | `verify/core.mbt` | 形式化谓词 | default subset predicate uses conjunction | **KILLED** |
| M46 | `cmd/main/main.mbt` | CLI | CLI count dispatch routed to ls | **KILLED** |

汇总：`killed=46 survived=0 errors=0 total=46`，`baseline restored: tests green`。

> 本轮修掉了 4 个"看似存活"的变异点：M27/M28（`extra.mbt` 空集守卫与随机上界）与 M32/M33（`search_index.mbt` 用子集位置代替记录下标）。前两者暴露的是断言缺口——原测试只验证"落在默认子集"，不验证"全范围可达"，互补测试后 M28 被确定性击杀；后两者本质是等价变异（`idx == default_idxs[i]`），已替换为真实错误（`names[i]` / `emoji_at(i)`）。

## 4. 性能基准（native release，`moon bench`，0.3.1 未改实现）

| 项 | 值 |
| --- | --- |
| `get(glyph)` | 340 ns |
| `get_by_name` | 190 ns |
| `shortcode()` | 252 ns |
| `search("face")` | 130 µs |
| `extract`（4 emoji） | 69 µs |
| `Group::count` | 94 ns |
| `with_skin_tone`（6 族 / 26 族） | 2.06 µs / 6.95 µs |

回归口径：0.3.1 只改数据索引与测试，热路径代码未动；`iter()` 100 项 18.8 µs 不变。详见 `docs/performance.md`。

## 5. 形式化（`moon prove`）

WSL Ubuntu + Z3 4.8.12：**5 goals proved / 1 package**（`mid_point` / `tone_selectable` / `family_offset` / `version_ge` / `in_default_subset`）。Windows 本地受 moon 工具链 `\\?` mkdir bug 影响（GAP-1），固定走 WSL 通道；CI 用 ubuntu runner。

## 6. 四层测试系统（落地状态）

| 层 | 内容 | 落点 | 状态 |
| --- | --- | --- | --- |
| L1 规范 | 测试分层、命名、D-xx 回归义务、豁免表 | `docs/test-strategy.md` §3 | ✅ |
| L2 观测 | 状态向量 S(t)=(p, cΔ, d, e, τ, tfb, f) 自动采集 | `scripts/metrics.mjs` → `docs/metrics.json` | ✅ |
| L3 门禁 | 通过率 / 核心 / 库 / 变更覆盖 / Flaky / 变异 / 台账 | CI 7 个 job + `pre-commit` + `release` | ✅ |
| L4 反馈 | 缺陷台账 ↔ 回归证据双向校验、夜间变异、阈值调参 | `scripts/check_ledger.mjs`、`ci.yml` schedule | ✅ |

双环：内环（fmt → check → 测试 → 覆盖率 → 台账）约 **0.5 s**（热缓存）；外环（46 点变异）为分钟级，只在夜间/手动/发版前跑。内环显著快于外环，符合 L1 反馈延迟定律。

## 7. 缺陷台账（`docs/defect-ledger.md`）

| ID | 症状 | 状态 | 证据 |
| --- | --- | --- | --- |
| D-01 | 24 条「同肤色双人 ❤」索引键错配（`get` 返回错误肤色组合） | fixed | `emoji_test.mbt` `regression D-01` + oracle 骨架断言 |
| D-02 | 生成器输出类型与入库契约不一致（`Array[Int]` vs `Array[Int32]`），再生成即漂移 | fixed | `data/gen.mbtx`（重生成后逐字节一致） |
| D-03 | `get("❤")` 命中而 `extract("a❤b")` 为空（两入口语义不一致，未披露） | open（已披露） | `extract_test.mbt` D-03 用例 + GAP-7；0.4.0 评估归一化 |
| D-04 | 变异 job 仅 `workflow_dispatch`，PR 可零覆盖合入 | fixed | `.github/workflows/ci.yml`（夜间 schedule + `metrics.mjs --check`） |

## 8. 门禁与复现命令

```bash
moon fmt --check                                   # 含 scripts/*.mbtx
moon check --deny-warn --target all                # 四目标零警告
moon info && git diff --exit-code -- '*.mbti'      # 契约零漂移
moon test --target native                          # 121 用例
moon test --target js|wasm|wasm-gc                 # 便携目标（各 121）
node scripts/metrics.mjs --check --repeat 2 --base HEAD   # p / cΔ / 覆盖 / Flaky
node scripts/check_ledger.mjs                      # 台账闭环
moon run scripts/mutation_test.mbtx                # 46 点变异（慢，可加 -- Mxx）
moon run scripts/coverage_gate.mbtx                # 快速覆盖率阈值
node scripts/check_pages.mjs                       # 展示页门禁
bash scripts/local_ci.sh --quick                   # 内环（跳过变异，含 prove）
wsl -e bash -c "cd /mnt/e/AA_WP/forMoonHankson/emoji.mbt && ~/.moon/bin/moon prove"
```

## 9. 结论与遗留

- **结论**：0.3.1 的测试系统从"用例集合"升级为"可执行的四层闭环"——观测自动产出、门禁可失败、缺陷必回归、慢检查降频而非删除。核心 99.6% / 库 97.1% / 变异 46/46 / 4 目标 121 全绿。
- **遗留（已在台账/边界页登记）**：D-03 语义归一化（0.4.0）；`main` 入口 9 行与 `random()` 系统源 1 行不计覆盖（豁免表已写明）。
- **已关闭（2026-12-09）**：`data/upstream/` 入库问题——改为 vendor 128 KB 的 crates.io tarball（`.vendor/emojis-0.9.1.crate`）+ `scripts/extract_upstream.mjs` 解包，CI job `data-repro` 实测「解包 → 生成 → 格式化」后 `data/*.mbt` 零差异（见 GAP-10）。
