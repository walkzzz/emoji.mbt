# emoji.mbt Agent Guide

MoonBit 项目：**walkzzz/emoji.mbt** —— 纯 MoonBit emoji 库（API 对齐 Rust `emojis` 0.9.1，Unicode 18.0）。包：根包（查询/分组/肤色/提取/增值 API）+ `data`（生成表）+ `examples/tour` + `verify`（形式化）+ `playground`（浏览器导出）。依赖：`moonbitlang/async`、`moonbitlang/x` 仅开发期脚本（`data/gen.mbtx`）使用；运行时库零 mooncakes 依赖（仅 core）。

> 当前版本 0.3.2：125 测试 × 四目标、核心 99.7%（289/290）/库 97.3%（354/364）覆盖、50/50 变异、5 goals proved。

## One-Line Summary

emoji.mbt 是**纯查表库**（非应用）：码点运算全部在生成期完成，运行时只做二分检索与迭代；四目标（native / wasm-gc / js / wasm）共用同一份代码，零 FFI、零目标条件编译。

## Developer roles and trust boundary

- **核心开发者**（walkzzz）：拥有 API 契约、数据管线（`data/gen.mbtx`）、verify 证明函数与包边界。
- **下游应用开发者**：调用公开 API（`get` / `iter` / `search` / 肤色族）；不依赖内部字段语义（`base_idx` / `variant_n` / `tone_idx` 仅文档披露，数据驱动）。
- **数据贡献者**：只改生成器或上游数据源，禁止手改 `data/*.mbt`（文件头注明 DO NOT EDIT）。
- **最终用户**：信任测试矩阵、覆盖率门槛、变异矩阵与形式化证明。

## Commands（门禁纪律）

```bash
moon check --deny-warn --target all   # 四目标零警告（native/js/wasm/wasm-gc）
moon test --target native             # 全量测试（黑盒/白盒/属性/CLI/doctest）
moon test --target js                 # 便携目标；wasm / wasm-gc 同理
node scripts/metrics.mjs --check      # 状态向量 + 覆盖率/变更覆盖/Flaky 门禁（推荐入口）
moon run scripts/coverage_gate.mbtx   # 快速覆盖率门槛：核心 >= 95%，库 >= 90%
node scripts/check_ledger.mjs         # 缺陷台账闭环（D-xx ↔ 回归证据）
node scripts/extract_upstream.mjs     # 从 .vendor/emojis-0.9.1.crate 解包 data/upstream/（sha256 校验）
moon run data/gen.mbtx && moon fmt    # 重新生成数据表；不改动 = 可复现（CI data-repro 同口径）
moon run scripts/mutation_test.mbtx   # 变异矩阵：全 KILLED 是回归红线（慢）
node scripts/check_pages.mjs          # 展示页门禁（构建 JS 产物 + 10 导出 + 语义 + 页面）
moon fmt                              # 格式化
moon info                             # 更新 .mbti 契约（git 入库，diff 必查）
bash scripts/local_ci.sh --quick      # 本地 CI（跳过变异，含 prove/coverage）
```

形式化验证走 WSL（Windows 本地 `moon prove` 有 `\\?` mkdir 平台 bug——EINVAL/EACCES，勿反复重试）：

```bash
wsl -e bash -c "cd /mnt/e/AA_WP/forMoonHankson/emoji.mbt && ~/.moon/bin/moon prove"
```

## Test Pattern

- 黑盒 `emoji_test.mbt`：公开行为（含 README doctest）。
- 白盒 `emoji_wbtest.mbt` / `emoji_prop_wbtest.mbt`：私有映射（`tone_from_idx` / `binary_search`）与数据不变量。
- 属性测试依赖需放 `for "wbtest"` 段（`quickcheck`）；基准依赖放 `for "test"` 段（`bench`）。
- 基准文件 `emoji_bench_test.mbt`：`test (b : @bench.T)` 无名测试块 + `b.bench(name=..., fn(){...})` + `b.keep(...)`。
- CLI 渲染纯函数（`render_*`）由 `cmd/main/cli_wbtest.mbt` 断言，`main` 只负责输出。

## Rules

- **纯 MoonBit、零 FFI**：禁止 C 绑定；禁止 target 条件编译。
- **数据单一事实源**：`data/*.mbt` 只能由 `moon run data/gen.mbtx` 生成；新增字段必须同步生成器与白盒不变量。
- **运行时纯查表**：emoji 的 ZWJ/VS16/肤色修饰符运算全部在生成期完成，禁止运行时解析码点。
- **形式化"已证明 = 已使用"**：`verify/` 的 `mid_point` / `tone_selectable` / `family_offset` / `version_ge` 必须在主包真实调用；新增证明函数须接入实现。
- **文档即实现**：语义变更先改 `docs/TEST_REPORT.md` 对应节，再动实现；数字以实测为准（README / CHANGELOG / TEST_REPORT 三处口径一致）。
- **变异基线**：`scripts/mutation_test.mbtx` 50 变异点全 KILLED（击杀率 100%）是回归红线；任何 SURVIVED 必须先补断言（等价变异需在脚本内写明理由）。
- **0.3.0 索引**：`search_index.mbt`（预计算名称 + 名称哈希）、`extract.mbt`（最长匹配）、`api_extra.mbt`（getter/计数）；新增索引需保持与线性实现一致（有白盒对比测试）。
- **已知边界见 `docs/known-gaps.md`**（真话台账），README 只写能力不写未兑现承诺。
- 注释纪律：中英双语 doc 只写非自明语义，禁止零价值注释。