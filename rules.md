# rules.md — walkzzz/emoji.mbt 开发规则全集

> 来源：walkzzz/image.mbt rules.md 模式，适配本仓库。优先级：防跑偏规则 > 项目规则 > 个人偏好。
> 每次新增规则回写本文件（R15）。

## 核心约束（不可违反）

- **禁止引入 C FFI 依赖** — 纯 MoonBit 实现，native/wasm-gc/js/wasm 四目标共用代码
- **禁止目标条件编译** — 不使用 target 条件分支；随机数用 `@random.Rand::chacha8(seed)` 保证四目标序列一致
- **数据单一事实源** — `data/` 下全部静态表由 `data/gen.mbtx` 从 emojis 0.9.1 `gen.rs` 生成，禁止手改生成物；重新生成必须走 gen.mbtx
- **契约忠实** — 对外 API 面（`docs/api_map.md`）与上游 emojis 0.9.1 一致；MoonBit 增值 API 必须在文档标注 `@since 0.1.0 moonbit`，不得冒充上游 API

## 开发规则

### R1 — 源码目录
库代码放根包（`emoji.mbt` 等 `.mbt` 文件）+ `data/`（生成表）；CLI 放 `cmd/main/`。

### R2 — 多手段测试
黑盒（`emoji_test.mbt`）覆盖公开行为，白盒（`emoji_wbtest.mbt`）覆盖内部不变量；每个 Sprint 交付前 `moon check` 0 error 0 warning、`moon test` 全通过。

### R3 — 代码文档注释
代码三级文档注释（包级、类型级、方法级），中英文可选但公开 API 必须有 doc 注释。

### R4 — README 规范
`README.md` 中文、`README.mbt.md` 英文（mooncakes 展示）；含可直接复制的最小示例。

### R5 — 迭代路线
按 `docs/roadmap.md` Sprint 推进，先制定后实施。

### R6 — 提交查证
每个 Sprint 完成后 commit，并回写 roadmap.md 状态 + commit hash。

### R7 — 自动迭代触发
无任务时自动触发新的路线迭代计划。

### R8 — 文档治理
每次迭代后更新 README、roadmap、changelog。

### R9 — 经验沉淀
开发经验教训沉淀到 agent memory。

### R10 — 一级子包文档
子包（`data/`、`cmd/main/`）有自己的 moon.pkg 说明（注释或 README）。

### R11 — 防跑偏规则（记/锁/回）
1. **记**：已确认的规则/负责人/截止时间写入留存区块
2. **锁**：与前序约定冲突的新要求，先停下标注冲突来源，问"谁有权改"
3. **回**：每完成一环回写"已交付 x，下环依赖 Y"

### R12 — 门禁
版本发布前必须执行 upstream-library-quality-gate 质量门禁（三步 + 发布 7 步流水线）。

### R13 — Warning 治理
每次迭代后 `moon check` 逐条处理 warning（修根因，禁止注释压制），目标 0 warning。弃用 API 全集见 `docs/api_map.md` §3.2。

### R14 — 占位 todo 检查
每次迭代后检查占位 todo 是否可推进；可推进立即推进，否则标注阻塞原因。

### R15 — 规则输出复用
所有规则输出到本文件，每次新增规则回写。

### R16 — 迭代清理
迭代后 `git status` 确认，删除临时文件/探针脚本/未跟踪垃圾文件，不入库 `_build/`。

### R17 — 覆盖率与变异红线
合入前 `moon run scripts/coverage_gate.mbtx` 必须通过（核心包 ≥ 95%、库含 CLI ≥ 90%）；`moon run scripts/mutation_test.mbtx` 必须全 KILLED。新增/修改核心逻辑须同步维护变异点，禁止降低门槛来"通过"。

### R18 — 形式化"已证明 = 已使用"
`verify/` 中的证明函数必须被主包实现真实调用（`mid_point` / `tone_selectable` / `family_offset` / `version_ge`）或数据不变量真实消费（`in_default_subset`）。新增 prove 义务必须同步接线，禁止只写不用的"装饰性证明"。CI prove job（Z3）为合入门禁。

### R19 — 数据表禁止手改
`data/*.mbt` 为生成物（文件头 DO NOT EDIT）；任何数据变更必须改 `data/gen.mbtx` 或上游数据源后重新生成，并跑白盒数据不变量与全量门禁。

## 代码约定

- block 风格：顶层项以 `///|` 分隔
- `snake_case` 函数/变量、`UpperCamel` 类型、测试名 `"函数名: 场景描述"`（唯一）
- 测试优先 `assert_eq`/`assert_true(pattern is ...)`；结构化调试输出用 `Debug` + `debug_inspect`
- 收尾统一 `moon info && moon fmt`，检查 `.mbti` diff 是否符合契约预期
- emoji 字符串含 ZWJ(U+200D)/VS16(U+FE0F)/肤色修饰符：**码点运算全部放生成期**，运行时纯查表，禁止运行时做码点解析
