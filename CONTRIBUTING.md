# 贡献指南（Contributing to emoji.mbt）

感谢关注 walkzzz/emoji.mbt —— 纯 MoonBit emoji 库（API 对齐 Rust `emojis` 0.9.1，Unicode 18.0）。本指南说明如何参与贡献。

## 开发环境

1. 安装 MoonBit 工具链（[官方教程](https://docs.moonbitlang.cn/)）：
   - Linux/macOS：`curl -fsSL https://cli.moonbitlang.com/install/unix.sh | bash`
   - Windows：`Set-ExecutionPolicy RemoteSigned -Scope CurrentUser; iex (irm https://cli.moonbitlang.com/install/powershell.ps1)`
2. 形式化验证（可选）：安装 [Z3](https://github.com/Z3Prover/z3/releases)（SMT solver）
3. 克隆仓库：`git clone https://github.com/walkzzz/emoji.mbt.git`

## 质量门禁（合入前必须全绿）

```bash
moon check --deny-warn --target all   # 四目标编译零警告
moon test                             # 全量测试（native）
moon test --target js                 # 便携目标
moon test --target wasm
moon test --target wasm-gc
moon run scripts/coverage_gate.mbtx   # 覆盖率门槛（核心 >= 95%，库 >= 90%）
moon prove                            # 形式化证明义务（需 Z3；Windows 用 WSL）
bash scripts/local_ci.sh --quick      # 与 CI 对齐的本地门禁
```

- `.mbti` 契约：公开 API 变更必须 `moon info` 更新并评审 diff（CI contract job 会拦截漂移）
- 新增 `pub` 定义：`///` 文档注释（中文 + English 双语）
- 数据表（`data/*.mbt`）为生成物，禁止手改；必须走 `moon run data/gen.mbtx`

## 编码规范

- 纯 MoonBit、零 FFI、四目标共用代码；禁止目标条件编译
- 元数据码点运算全部放生成期，运行时纯查表
- 测试：黑盒（`*_test.mbt`）+ 白盒（`*_wbtest.mbt`）+ 属性（quickcheck）+ 基准（bench）
- 变异基线：`scripts/mutation_test.mbtx` 全 KILLED 是回归红线（新增/修改核心逻辑须同步维护变异点）
- 详见根目录 `rules.md` 与 `AGENTS.md`

## 提交流程

1. Fork → 特性分支（`feat/xxx`）
2. 提交前跑全部门禁命令
3. Pull Request → CI 全绿（check/contract/prove/test/portable/coverage 六类 job）
4. 变更记录补入 `CHANGELOG.md`

## 反馈渠道

- GitHub Issues（缺陷/特性请求；先查 `docs/known-gaps.md`）
- 安全漏洞请走 [SECURITY.md](SECURITY.md) 的私下披露渠道