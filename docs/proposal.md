# 立项申报书（0.3.0）

## 1. 基本信息

- 项目：walkzzz/emoji.mbt — 纯 MoonBit emoji 查表库
- 仓库：<https://github.com/walkzzz/emoji.mbt>
- 在线演示：<https://walkzzz.github.io/emoji.mbt/>
- 版本：0.3.0（mooncakes 已发布 0.1.0；0.2.0/0.3.0 待发布）
- 许可证：Apache-2.0（数据派生自 Unicode 18.0，第三方声明见 `THIRD_PARTY_NOTICES.md`）

## 2. 背景与问题

emoji 已成为中文互联网的基础表达单元，但 MoonBit 生态缺少一个**纯查表、四目标一致**的
emoji 库：应用要么内嵌不完整的短码表，要么依赖其他语言运行时。项目把 Unicode 18.0 的
3,963 条记录（1,923 个默认肤色）转成静态表，提供查询、搜索、文本提取、肤色、分组与
版本过滤，运行时零第三方依赖。

## 3. 差异化

1. **四目标一致**：native / wasm / wasm-gc / js 共用同一份代码，零 FFI、零条件编译。
2. **推理层能力**：CLDR 名称搜索（预计算）与文本提取（最长匹配，支持肤色/ZWJ/旗帜），
   超出上游 Rust `emojis` 的纯查表范围。
3. **可验证工程质量**：99×4 测试、核心 98%/库 96% 覆盖、17/17 变异、5 goals proved、
   CI 四目标门禁。
4. **可交互交付**：10 个浏览器导出 + 五张演示卡（搜索/查询/肤色/提取/随机），
   发布后 40 项真实浏览器验收。

## 4. 技术方案

- 数据管线：`data/gen.mbtx` 从上游 `gen.rs` 物化静态表（禁止手改）。
- 查询：glyph 压缩表二分；名称哈希 O(1)；短码表；默认子集迭代。
- 搜索：预计算小写名称线性扫描（1,923 条，130 µs）；语义与旧实现逐项一致。
- 提取：全表 glyph 索引 + 最长 16 字符匹配（69 µs / 4 个 emoji）。
- 肤色：base/variant/tone 偏移，族内 1–26 档。
- 形式化：中点溢出、肤色域、族偏移、版本比较、默认子集五个目标接入实现。

## 5. 交付物

| 交付 | 位置 |
|---|---|
| MoonBit 包 | `walkzzz/emoji.mbt@0.3.0` |
| 数据表 | `data/`（生成物 + 生成器） |
| CLI | `cmd/main`（ls/search/find/show/count） |
| 示例 | `examples/tour` |
| 浏览器演示 | `playground/` + `docs/`（Pages 已上线） |
| 文档 | 双 README + 架构/性能/对比/迁移/安全/自评/API/测试/门禁/边界 |

## 6. 里程碑

| 版本 | 内容 | 状态 |
|---|---|---|
| 0.1.0 | 核心 API + 数据管线 + CLI + 发布 | ✅ 2026-11-17 |
| 0.2.0 | 形式化、属性/基准/CLI 测试、覆盖率、变异、CI | ✅ 2026-11-20 |
| 0.3.0 | getter、名称哈希、提取、分组计数、Pages 演示、立项文档 | ✅ 2026-11-23（待发布） |
| 0.4.0 | trigram 搜索、零分配迭代、错误契约、依赖隔离 | 规划 |

## 7. 风险与边界

- `search` 仍 O(n)（已预计算，130 µs）；trigram 索引需 wasm 初始化预算验证。
- 数据随上游更新；升级走生成器，不手改。
- 单人维护；响应时效依赖个人。
- 不做渲染、语义分析、网络/文件 IO。

## 8. 评审预判

1. 是否只是上游移植？→ 上游只做查表；本项目新增提取、预计算索引、分组计数、Pages 交付。
2. 性能是否达标？→ 名称 190 ns、search 130 µs、提取 69 µs，边界与复现命令齐全。
3. 质量是否可复算？→ 99×4、98/96、17/17、5 goals，命令见 `docs/known-gaps.md`。
4. 是否有真实交付？→ mooncakes 0.1.0 已发布，0.3.0 待发布；Pages 在线可访问。
5. 许可证是否清晰？→ Apache-2.0 + Unicode License v3/gemoji MIT 声明。

## 9. 证据索引

`docs/architecture.md` · `docs/performance.md` · `docs/comparison.md` · `docs/assessment.md` ·
`docs/TEST_REPORT.md` · `docs/GATE_REPORT.md` · `docs/known-gaps.md`