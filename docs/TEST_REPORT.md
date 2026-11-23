# walkzzz/emoji.mbt 测试报告（CRAP / 变异 / 基准 / 形式化 / 多手段）

> 日期：2026-11-23 · 负责人：walkzzz · 范围：walkzzz/emoji.mbt 0.3.0
> 工具：`moon check --deny-warn --target all` / `moon test` / `moon coverage` / `moon bench` / `moon prove`（WSL + Z3）/ `scripts/*.mbtx`

## 1. 测试矩阵总览

| 手段 | 文件 | 用例数 | 状态 |
| --- | --- | --- | --- |
| 黑盒契约（查询/分组/肤色/增值 API/getter/索引/extract） | `emoji_test.mbt` + `api_extra_test.mbt` + `search_index_test.mbt` + `extract_test.mbt` | 48 | ✅ |
| 白盒边界 + 数据不变量 + 预计算/哈希一致性 | `emoji_wbtest.mbt` + `search_index_wbtest.mbt` | 24 | ✅ |
| 属性测试（quickcheck，seed 2026-2034） | `emoji_prop_wbtest.mbt` | 9 | ✅ |
| CLI 渲染白盒 | `cmd/main/cli_wbtest.mbt` | 13 | ✅ |
| README 可执行 doctest（`mbt check`） | `README.mbt.md` | 5 | ✅ |
| **合计（`moon test` 计数）** | | **99** | **99/99 全绿** |

补充：

- `emoji_bench_test.mbt` 基准 11 项（不计入 Total，见 §4）。
- 四目标实测：**native 99/99、js 99/99、wasm 99/99、wasm-gc 99/99**；`moon check --deny-warn --target all` 零警告。
- 可执行不变量：`verify.in_default_subset` 被白盒数据不变量直接调用；`mid_point` / `tone_selectable` / `family_offset` / `version_ge` 被实现真实调用。

## 2. 覆盖率与 CRAP

覆盖率采集：`moon test --target native --enable-coverage` + `moon coverage report -f full_summary`。

| 范围 | 覆盖 / 总行 | 覆盖率 | 门槛 |
| --- | --- | --- | --- |
| 核心包（根包 + `verify`，排除 CLI / 生成表 / 示例 / playground） | **265 / 268** | **98%** | ≥ 95% ✅ |
| 总体（根包 + verify + `cmd/main`，排除生成表 / 示例 / playground） | **330 / 342** | **96%** | ≥ 90% ✅ |

新增代码覆盖（0.3.0）：`search_index.mbt` 30/30、`extract.mbt` 26/26、`api_extra.mbt` 26/26。

未覆盖行分布（12 行）：

- `extra.mbt`（3 行）：`random()` 的系统随机源创建（测试走 `random_with` 可控种子）与空集防御分支（数据恒为 1,923 条，运行期不可达）。
- `cmd/main/main.mbt`（9 行）：`main` 入口（argv 读取与 stdout 输出）；全部渲染逻辑由 13 项 CLI 白盒测试覆盖。
- `examples/tour`（24 行）与 `playground`（63 行）：演示代码，不参与覆盖率门槛。

**CRAP 公式**：`CRAP = comp² × (1 − cov)³ + comp`；核心包 cov = 98% → (1−cov)³ ≈ 0.000008。

| 函数（控制流） | comp | CRAP | 风险 |
| --- | --- | --- | --- |
| `binary_search`（二分 + 三分支比较） | 4 | ≈ 4.0 | 低 |
| `unicode_version`（映射线性查找） | 4 | ≈ 4.0 | 低 |
| `search`（预计算线性 + 条件） | 3 | ≈ 3.0 | 低 |
| `get_by_name`（哈希 + Option） | 2 | ≈ 2.0 | 低 |
| `extract`（窗口递减 + 索引查找） | 3 | ≈ 3.0 | 低 |
| `skin_tones` / `with_skin_tone`（边界 + 族展开） | 3 | ≈ 3.0 | 低 |

**结论**：控制流函数 CRAP 全部 < 10；高分支计数的 `match` 为纯数据映射，不含判断逻辑。

## 3. 变异测试（`scripts/mutation_test.mbtx`）

| ID | 变异 | 结果 |
| --- | --- | --- |
| M01 | 二分比较操作数对调 | **KILLED** |
| M02 | 二分上界 `lo <= hi` → `lo < hi` | **KILLED** |
| M03 | 二分下界 `mid + 1` → `mid + 2` | **KILLED** |
| M04 | emoji→Unicode 版本映射只比较 major | **KILLED** |
| M05 | 肤色可选域上界 25 → 26 | **KILLED** |
| M06 | `with_skin_tone` 族边界 `>=` → `>` | **KILLED** |
| M07 | 主短码取首 → 取尾 | **KILLED** |
| M08 | 分组回落 `Flags` → `Symbols` | **KILLED** |
| M09 | `count()` 返回全量记录而非默认子集 | **KILLED** |
| M10 | 名称哈希去重取反 | **KILLED** |
| M11 | 搜索大小写折叠失效 | **KILLED** |
| M12 | 版本过滤操作数对调 | **KILLED** |
| M13 | CLI `count` 分发到 `ls` | **KILLED** |
| M14 | extract 最长匹配窗口坍缩为 1 | **KILLED** |
| M15 | extract 前进忽略匹配长度 | **KILLED** |
| M16 | 分组计数每条 +2 | **KILLED** |
| M17 | shortcodes 返回内部数组（不复制） | **KILLED** |

**结果：killed=17 / survived=0（击杀率 100%），基线恢复后 99/99 绿。**

## 4. 基准测试（`moon bench` 实测，`emoji_bench_test.mbt`）

native release，10 × 100000 runs（长迭代项按采样）：

| 基准 | 实测（mean ± σ） | 量级 |
| --- | --- | --- |
| `get_glyph_hit` | **340.77 ns ± 26.94 ns** | 亚微秒 |
| `get_glyph_miss` | **196.25 ns ± 5.61 ns** | 亚微秒 |
| `get_by_shortcode` | **251.67 ns ± 11.42 ns** | 亚微秒 |
| `get_by_name_hash` | **190.38 ns ± 15.91 ns** | 亚微秒 |
| `iter_take_100` | **18.80 µs ± 6.28 µs** | 百项微秒级 |
| `count` | **93.61 ns ± 19.40 ns** | 亚微秒 |
| `search_face` | **130.38 µs ± 8.66 µs** | 亚毫秒 |
| `extract_mixed` | **69.26 µs ± 5.73 µs** | 微秒级 |
| `group_count` | **94.28 ns ± 29.39 ns** | 亚微秒 |
| `skin_family_6` | **2.06 µs ± 164.54 ns** | 微秒 |
| `skin_family_26` | **6.95 µs ± 807.17 ns** | 微秒 |

**结论**：glyph/名称/短码/计数均亚微秒；`search` 预计算后 130 µs；`extract` 69 µs / 4 个 emoji；
`Group::count` 预计算后 94 ns。边界见 `known-gaps.md` GAP-4/GAP-5/GAP-6。

## 5. 形式化验证（`moon prove`，WSL Ubuntu + Z3 4.8.12）

| 项 | 结果 |
| --- | --- |
| 运行环境 | WSL Ubuntu + moon 0.1.20261117 + **Z3 4.8.12** |
| 证明目标 | **5 goals proved / 1 of 1 packages** |
| `mid_point` | `lo >= 0 ∧ lo <= hi ⊢ lo <= res <= hi`（二分中点安全 + Int32 溢出防护） |
| `tone_selectable` | `res == (idx >= 0 ∧ idx <= 25)`（肤色可选域） |
| `family_offset` | `base >= 0 ∧ 0 <= ti < n ⊢ base <= res < base + n`（族内偏移） |
| `version_ge` | 版本过滤字典序 |
| `in_default_subset` | 默认肤色子集谓词 |
| 方法 | 「已证明 = 已使用」：5 个证明函数全部接入主包实现或数据不变量 |

Windows 本地 `moon prove` 存在工具链 `\\?` mkdir 平台 bug（GAP-1），WSL 为稳定 prove 通道；CI prove job 走 ubuntu runner。

## 6. 结论

- **99/99 测试全绿**（native；黑盒/白盒/属性/CLI/doctest 五层）；js / wasm / wasm-gc 同测试集全绿；四目标 `moon check --deny-warn` 零警告。
- **覆盖率 98% 核心 / 96% 库**，门槛脚本硬门禁（`scripts/coverage_gate.mbtx`）。
- **变异击杀率 100%（17/17）**；控制流函数 CRAP < 10。
- **形式化 5 goals proved**（WSL + Z3 4.8.12），证明函数全部被真实调用。
- **基准**：名称哈希 190 ns、search 130 µs、extract 69 µs、分组计数 94 ns。
- 质量门禁复评见 `docs/GATE_REPORT.md`；立项自评见 `docs/assessment.md`。