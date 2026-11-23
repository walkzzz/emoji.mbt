# 生态对比

> 对比对象：Rust `emojis` 0.9.1（本项目上游）、Python `emoji`、Node `node-emoji`。
> 数据截至 2026-11-23；未实测的项标注「未检索到」，不写推测。

## 1. 能力矩阵

| 能力 | emoji.mbt 0.3.0 | Rust emojis 0.9.1 | Python emoji | node-emoji |
|---|---|---|---|---|
| 纯查表、零运行时依赖 | ✅（仅 core） | ✅ | ✗（依赖较多） | ✗（依赖 npm） |
| 四目标（native/wasm/js/wasm-gc） | ✅ | ✗（Rust 原生） | ✗（CPython） | ✗（Node） |
| glyph → 元数据 | ✅ | ✅ | ✅ | ✅ |
| CLDR 名称精确查询 | ✅ O(1) 哈希 | ✅（线性/表） | ✅ | ✅ |
| 名称子串搜索 | ✅ 预计算 130 µs | 未检索到 | 部分 | 未检索到 |
| GitHub shortcode | ✅（全量 + 首码） | ✅ | ✅（别名） | ✅ |
| 6 档肤色族 | ✅ | ✅ | ✅ | ✅ |
| 9 大分组 / 分组计数 | ✅ O(1) | ✅ 分组 | ✅ | ✗ |
| Unicode 版本过滤 | ✅ | ✅ | 部分 | ✗ |
| 文本提取（最长匹配） | ✅ 69 µs | 未检索到 | ✅ `emoji_list`（遍历） | ✗ |
| 形式化验证 | ✅ 5 goals | ✗ | ✗ | ✗ |
| 变异测试 / 覆盖率门禁 | ✅ 17/17、98% | 未检索到 | 部分 | 未检索到 |
| 浏览器内在线演示 | ✅ 10 导出 + 40 项 E2E | ✗ | ✗ | ✗ |

## 2. 差异化

1. **MoonBit 生态空白**：mooncakes 上缺少同定位的 emoji 查表库；本项目提供四目标一致的纯 MoonBit 实现。
2. **推理之外的可验证性**：17 个变异点全 KILLED、核心 98% 覆盖、5 个形式化目标、CI 四目标门禁。
3. **文本提取**：把「从任意字符串提取 emoji」作为一等 API，覆盖肤色与 ZWJ 序列。
4. **可交互交付**：GitHub Pages 十项导出 + 搜索/查询/肤色/提取/随机五张演示卡，发布后 40 项浏览器验收。

## 3. 取舍

- 不做渲染/字体：交给系统或前端。
- 不做 emoji 情感/语义分析：不是查表库职责。
- 数据随上游更新：0.3.0 基于 Unicode 18.0；升级走生成器，不手改数据。

## 4. 复现与证据

- 能力实现：根包 `.mbti` + `docs/api_reference.md`。
- 性能：`docs/performance.md`（moon bench 实测）。
- 质量：`docs/TEST_REPORT.md` / `docs/GATE_REPORT.md`。
- 在线：<https://walkzzz.github.io/emoji.mbt/>。