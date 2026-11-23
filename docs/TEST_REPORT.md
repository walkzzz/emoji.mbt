# walkzzz/emoji.mbt 测试报告（CRAP / 变异 / 基准 / 形式化 / 多手段）

> 日期：2026-11-20 · 负责人：walkzzz · 范围：walkzzz/emoji.mbt 0.2.0（工程增强批次）
> 工具：`moon check --deny-warn --target all` / `moon test` / `moon coverage` / `moon bench` / `moon prove`（WSL + Z3）/ `scripts/*.mbtx`

## 1. 测试矩阵总览

| 手段 | 文件 | 用例数 | 状态 |
| --- | --- | --- | --- |
| 黑盒契约（查询/分组/肤色/增值 API） | `emoji_test.mbt` | 31 | ✅ |
| 白盒边界 + 数据不变量 | `emoji_wbtest.mbt` | 19 | ✅ |
| 属性测试（quickcheck，seed 2026-2032） | `emoji_prop_wbtest.mbt` | 7 | ✅ |
| CLI 渲染白盒 | `cmd/main/cli_wbtest.mbt` | 13 | ✅ |
| README 可执行 doctest（`mbt check`） | `README.mbt.md` | 5 | ✅ |
| **合计（`moon test` 计数）** | | **75** | **75/75 全绿** |

补充：

- `emoji_bench_test.mbt` 基准 8 项（不计入 Total，见 §4）。
- 四目标实测：**native 75/75、js 75/75、wasm 75/75、wasm-gc 75/75**；`moon check --deny-warn --target all` 零警告。
- 可执行不变量：`verify.in_default_subset` 被白盒数据不变量直接调用；`mid_point` / `tone_selectable` / `family_offset` / `version_ge` 被实现真实调用。

## 2. 覆盖率与 CRAP

覆盖率采集：`moon test --target native --enable-coverage` + `moon coverage report -f full_summary`。

| 范围 | 覆盖 / 总行 | 覆盖率 | 门槛 |
| --- | --- | --- | --- |
| 核心包（根包 + `verify`，排除 CLI 与生成表） | **191 / 194** | **98%** | ≥ 95% ✅ |
| 总体（根包 + verify + `cmd/main`，排除生成表与示例） | **256 / 268** | **95%** | ≥ 90% ✅ |

未覆盖行分布（12 行）：

- `extra.mbt`（2 行）：`random()` 的系统随机源创建（测试走 `random_with` 可控种子）+ `random_with` 空集防御分支（`c == 0` → None，数据恒为 1923 条，运行期不可达）。
- `cmd/main/main.mbt`（3 行）：`main` 入口（argv 读取与 stdout 输出）——不在测试进程中执行；全部渲染逻辑（`render` / `render_ls` / `render_search` / `render_find` / `render_show` / `render_detail` / `render_count` / `usage_text`）由 13 项 CLI 白盒测试覆盖。
- `examples/tour/main.mbt`（7 行）：可运行演示代码，不参与覆盖率门槛度量。

**CRAP 公式**：`CRAP = comp² × (1 − cov)³ + comp`；核心包 cov = 98% → (1−cov)³ ≈ 0.000008。

| 函数（控制流） | comp | CRAP | 风险 |
| --- | --- | --- | --- |
| `binary_search`（二分 + 三分支比较） | 4 | ≈ 4.0 | 低 |
| `unicode_version`（映射线性查找） | 4 | ≈ 4.0 | 低 |
| `skin_tones` / `with_skin_tone`（边界 + 族展开） | 3 | ≈ 3.0 | 低 |
| `search` / `get_by_name`（线性扫描 + 条件） | 3 | ≈ 3.0 | 低 |
| `tone_from_idx` / `tone_to_idx` / `to_string` 表驱动 match | 27（分支计数） | 27 | 低（纯映射、无逻辑分支、覆盖率 100%，CRAP 公式对表驱动 match 失真） |

**结论**：控制流函数 CRAP 全部 < 10；高分支计数的 `match` 为纯数据映射，不含判断逻辑。

## 3. 变异测试（`scripts/mutation_test.mbtx`，MoonBit 脚本闭环）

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
| M10 | 名称查询谓词取反 | **KILLED** |
| M11 | 搜索大小写折叠失效 | **KILLED** |
| M12 | 版本过滤操作数对调 | **KILLED** |
| M13 | CLI `count` 分发到 `ls` | **KILLED** |

**结果：killed=13 / survived=0（击杀率 100%），基线恢复后 75/75 绿。** 二分语义、版本映射、(0,6) vs (0,7) minor 区分、肤色边界、短码优先级、分组回落、默认子集契约、搜索大小写、版本过滤方向与 CLI 分发均被有效守护。

## 4. 基准测试（`moon bench` 实测，`emoji_bench_test.mbt`）

native release，10 × 100000 runs（长迭代项按采样）：

| 基准 | 实测（mean ± σ） | 量级 |
| --- | --- | --- |
| `get_glyph_hit` | **291.18 ns ± 11.84 ns** | 亚微秒 |
| `get_glyph_miss` | **206.18 ns ± 20.28 ns** | 亚微秒 |
| `get_by_shortcode` | **256.59 ns ± 20.16 ns** | 亚微秒 |
| `count` | **111.02 ns ± 32.97 ns** | 亚微秒 |
| `iter_take_100` | **13.30 µs ± 808.10 ns** | 百项微秒级 |
| `search_face`（O(n) 子串） | **214.09 µs ± 28.87 µs** | 亚毫秒 |
| `skin_family_6` | **1.89 µs ± 168.76 ns** | 微秒 |
| `skin_family_26` | **7.67 µs ± 469.77 ns** | 微秒 |

**结论**：O(log n) 查询亚微秒级；`iter()` 惰性化后百项迭代 13.3 µs；O(n) 搜索亚毫秒级（边界见 `known-gaps.md` GAP-4）。

## 5. 形式化验证（`moon prove`，WSL Ubuntu + Z3 4.8.12）

| 项 | 结果 |
| --- | --- |
| 运行环境 | WSL Ubuntu + moon 0.1.20261117 + **Z3 4.8.12** |
| 证明目标 | **5 goals proved / 1 of 1 packages** |
| `mid_point` | `lo >= 0 ∧ lo <= hi ⊢ lo <= res <= hi`（二分中点安全 + Int32 溢出防护，`binary_search` 真实调用） |
| `tone_selectable` | `res == (idx >= 0 ∧ idx <= 25)`（肤色可选域，`tone_from_idx` 真实调用） |
| `family_offset` | `base >= 0 ∧ 0 <= ti < n ⊢ base <= res < base + n`（肤色族内偏移不越界，`with_skin_tone` 真实调用） |
| `version_ge` | `res == (major_a > major_b ∨ (major_a == major_b ∧ minor_a >= minor_b))`（版本过滤字典序，`iter_version_ge` 真实调用） |
| `in_default_subset` | `res == (base_idx < 0 ∨ tone_idx == 0)`（默认子集谓词，白盒数据不变量真实调用） |
| 方法 | 「已证明 = 已使用」：5 个证明函数全部接入主包实现或数据不变量；证明义务由 Z3 机器可查 |

Windows 本地 `moon prove` 存在工具链 `\\?` mkdir 平台 bug（见 `known-gaps.md` GAP-1），WSL 为稳定 prove 通道；CI prove job 走 ubuntu runner。

## 6. 结论

- **75/75 测试全绿**（native；黑盒/白盒/属性/CLI/doctest 五层）；js / wasm / wasm-gc 同测试集全绿；四目标 `moon check --deny-warn` 零警告。
- **覆盖率 98% 核心 / 95% 库**，门槛脚本硬门禁（`scripts/coverage_gate.mbtx`）。
- **变异击杀率 100%（13/13）**；控制流函数 CRAP < 10。
- **形式化 5 goals proved**（WSL + Z3 4.8.12），证明函数全部被真实调用。
- **基准**：O(log n) 查询亚微秒级、百项迭代 13.3 µs、O(n) 搜索亚毫秒级。
- 质量门禁复评见 `docs/GATE_REPORT.md`。