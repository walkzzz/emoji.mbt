# walkzzz/emoji.mbt 迭代路线图

> 上游：Rust `emojis` 0.9.1（Unicode 18.0）→ MoonBit 纯移植，四目标
> API 对齐地图：`docs/api_map.md`（S0 产出，单一权威）

## Sprint 总览

| Sprint | 内容 | 状态 | commit |
|--------|------|------|--------|
| S0 | API 盘点：0.9.1 源码实证 + 标准库探针 + 数据管线定案 | ✅ 完成 2026-11-17 | （文档提交） |
| S1 | 骨架：目录改名、moon.mod 元数据、rules.md、roadmap | ✅ 完成 2026-11-17 | 277a5a2 |
| S2 | 数据管线：gen.mbtx 解析 gen.rs → data 静态表 + 一致性测试 | ✅ 完成 2026-11-17 | 46e155d |
| S3 | 核心 API：Emoji/iter/get/get_by_shortcode + 索引 | ✅ 完成 2026-11-17 | d07fa6f |
| S4 | 分组与皮肤：Group::iter/emojis、skin_tone/skin_tones/with_skin_tone | ✅ 完成 2026-11-17 | d07fa6f |
| S5 | 增值 API：count/random/search/get_by_name、Version 比较与过滤 | ✅ 完成 2026-11-17 | f7901dd |
| S6 | CLI：cmd/main（ls/search/find/show/count） | ✅ 完成 2026-11-17 | a5f2a1c |
| S7 | 文档与验证：README.mbt.md 可执行文档、api_reference、（可选）moon prove | ✅ 完成 2026-11-17 | 8e14fee |
| S8 | 发布：Warning 终审 → 质量门禁三步 → 发布 7 步 → moon publish | ✅ 完成 2026-11-17 | a68449d（tag v0.1.0） |

## 发布记录

- **0.1.0 已发布至 mooncakes.io**（2026-11-17）：`moon publish` Server 200 OK；dry-run 预检 202 Accepted
- 安装：`moon add walkzzz/emoji.mbt`
- 质量门禁：PASS，94/100（优秀）；一票否决 0/7
- 0.2.0 整改项：① 隔离 gen.mbtx 开发期依赖（async/x）；② moon coverage 量化覆盖率；③ iter() 惰性化

## S0 已交付

- `docs/api_map.md`：上游 3 个顶层函数 + Emoji 11 方法 + Group/SkinTone/Version 全签名（lib.rs 744 行源码实证）
- 关键修正：0.9.1 无 subgroup/keywords API；search 降级为 MoonBit 增值 API
- 数据管线改道：gen.rs 单一事实源（放弃三源合并解析）
- 标准库探针结论：可用 API + 弃用清单锁定（api_map.md §3）

## 验收基线（每 Sprint）

```bash
moon check --deny-warn --target all   # 四目标零警告
moon test                              # 全目标全通过
moon info && moon fmt                  # .mbti 契约 + 格式
```
