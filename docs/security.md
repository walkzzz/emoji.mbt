# 安全与供应链说明

> 面向集成方与评审：本项目的攻击面、第三方资产、数据完整性与漏洞披露流程。

## 1. 范围

| 资产 | 形态 | 运行环境 |
|---|---|---|
| 库（根包） | 纯 MoonBit | native / wasm / wasm-gc / js |
| CLI（`cmd/main`） | 纯 MoonBit 可执行 | 本地终端，只读 argv |
| 生成器（`data/gen.mbtx`、`scripts/*.mbtx`） | 开发期脚本 | 维护者本地 / CI |
| 浏览器演示（`playground/`、`docs/`） | JS 产物 + 静态页 | 用户浏览器，本地计算 |

## 2. 第三方资产

| 组件 | 版本 | 许可证 | 是否进入运行时 |
|---|---|---|---|
| `moonbitlang/core` | 工具链内置 | Apache-2.0 | 是（唯一运行时依赖） |
| `moonbitlang/async` | 0.22.9 | Apache-2.0 | 否（仅开发期脚本） |
| `moonbitlang/x` | 0.5.7 | Apache-2.0 | 否（仅开发期脚本） |
| Rust `emojis` | 0.9.1 | MIT OR Apache-2.0 | 否（API/生成逻辑来源） |
| Unicode emoji data | 18.0 | Unicode License v3 | 数据派生 |
| gemoji | 4.1.0 | MIT | 数据派生 |

完整声明见 `THIRD_PARTY_NOTICES.md`；根许可证为 Apache-2.0。

## 3. 攻击面

- **无 FFI**：不绑定 C/C++/系统库，不存在跨语言内存边界。
- **无网络**：库与 CLI 不发起任何网络请求；演示页也不请求后端或第三方接口。
- **无文件 IO（库）**：CLI 只读命令行参数；生成器是开发期脚本，不随库分发。
- **无动态代码执行**：纯查表 + 索引，不存在 eval/反射。
- **无全局可变副作用**：惰性索引缓存只读语义等价（见架构文档）。

## 4. 数据完整性

1. `data/*.mbt` 只能由 `moon run data/gen.mbtx` 生成，文件头标注 DO NOT EDIT。
2. 生成器从上游 `gen.rs` 解析，版本/分组/短码同源；CI 检查 `.mbti` drift。
3. 数据不变量由白盒/属性测试覆盖（族结构、肤色域、默认子集、glyph 索引）。
4. 升级数据 = 更新上游 + 重跑生成器 + 全量门禁，不接受手改数据。

## 5. 依赖与更新策略

- 运行时仅 `moonbitlang/core`（随工具链），无第三方包锁定问题。
- 开发期依赖固定在 `moon.mod`；升级需通过四目标测试、覆盖率、变异与文档门禁。
- 已披露 `async`/`x` 不进入运行时（`docs/known-gaps.md` GAP-2）。

## 6. 构建与发布

- CI：`moon check --deny-warn --target all`、四目标测试、覆盖率、变异（手动/周期）。
- 发布：`release.yml`（手动 `RELEASE` 确认 + dry-run + publish），发布包经 `moon publish --dry-run` 校验。
- 演示：`scripts/check_pages.mjs` 在本地重新构建 JS 并验证 10 个导出与语义。

## 7. 漏洞披露

- 渠道与响应时限见 `SECURITY.md`。
- 修复流程：最小补丁 → 新增回归测试 → 四目标 + 变异门禁 → CHANGELOG → 版本递增。
- 不在公开 issue 中贴敏感细节，先私下沟通。

## 8. 隐私

- 库与 CLI 不采集、不传输任何用户数据。
- 演示页的输入只在浏览器内存中处理，不上传；主题偏好仅写 `localStorage`。

## 9. 已知限制

- 单人维护，响应时效依赖个人（已在自评中披露）。
- 无类型化错误契约（`Option` 足够当前查询面）。
- 数据准确性依赖上游 Unicode/gemoji；发现数据错误以上游修正为准。