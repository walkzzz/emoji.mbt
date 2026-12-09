# 缺陷台账（D-xx）

> 闭环规则：每条缺陷必须有唯一 ID、根因、修复动作与回归证据；`fixed` 条目必须被测试代码
> 中的 `D-xx` 引用（或在「回归/证据」列给出仓库内可验证的文件路径），由
> `node scripts/check_ledger.mjs` 双向校验。`open` 条目必须写明下一步，禁止「发现了但没人管」。
>
> 依据：《测试系统理论》A3（闭合性）与 L7（闭环增值）——缺陷 → 用例 → 门禁是质量资产的复利来源。

| ID | 发现版本 | 症状 | 根因 | 修复 | 回归/证据 | 状态 |
| --- | --- | --- | --- | --- | --- | --- |
| D-01 | 0.3.1 全量 oracle | `get("👨🏼‍❤‍👨🏼")` 返回 `👨🏼‍❤️‍👨🏻`（第二人肤色从 MediumLight 变成 Light）；共 24 个「同肤色双人 ❤ 序列」的最小限定键错配 | 上游 `emojis 0.9.1` 的 `src/gen/unicode.rs` 把这些键指向了相邻肤色记录（如 2524 而非 2516）；旧测试只抽样 300 个键，未覆盖该对角线 | `data/gen.mbtx` 增加骨架（去 VS16）重映射：键与目标骨架不一致且存在唯一同骨架记录时以记录为准（修复 24 条，保留 12 条截断键）；重新生成 `data/index_data.mbt` | `emoji_test.mbt` 的 `regression D-01`（12 组显式对照）+ `oracle_wbtest.mbt` 的「glyph_index 键与目标同骨架」5399 键全量断言 | fixed |
| D-02 | 0.3.1 数据再生成 | `moon run data/gen.mbtx` 产出的表类型是 `Array[Int]`，与入库的 `Array[Int32]` 契约不一致；重新生成会让 `data` 包 `.mbti` 漂移并触发编译错误 | 生成器 `emit_*_array` 的类型串与入库数据（经 `moon fmt` 与手工契约）不同步；且 `data/upstream/` 未入库，CI 无法复现生成，漂移长期无人发现 | 生成器统一输出 `Array[Int32]` / `(String, Int32)` / `(Int32, Int32, Int32, Int32)`；本地重新生成 + `moon fmt` 后与 HEAD 逐字节一致（除 D-01 的 24 行） | `data/gen.mbtx`（修复点；本地复现命令见文件头） | fixed |
| D-03 | 0.3.1 提取语义审查 | `get("❤")` 命中 `❤️`，但 `extract("a❤b")` 返回空——同一份数据，两条入口对「未限定序列」的处理不一致，且文档未披露 | `get` 用 `glyph_index`（含上游的最小限定键），`extract` 用记录 glyph 自建的索引（只有完全限定形态）；这是实现路径差异，不是数据缺陷 | 暂不改变行为（提取按「具体 glyph」返回是 0.3.0 的设计），补文档与回归锁定现状，避免后续无声漂移 | `docs/known-gaps.md` GAP-7；`extract_test.mbt` 的「未限定序列不提取」用例 | open |
| D-04 | 0.3.1 门禁审计 | 变异矩阵 job 只在 `workflow_dispatch` 触发，等于没有门禁；PR 合并只受静态覆盖率阈值约束，新增代码可以零覆盖合入 | 门禁强度与维护成本未分层（L4/L2 定律），慢检查被直接摘掉而不是降频 | 变异改为每日 `schedule` + 发版前手动强制；覆盖率 job 改用 `scripts/metrics.mjs --check`，加变更覆盖率 ≥80% 与 Flaky=0 | `.github/workflows/ci.yml`（`mutation` / `coverage` job） | fixed |

## 口径说明

- **d 缺陷密度**：本表 D-01 属数据层（1 条 / 20k 行生成表），D-03 属语义边界；不按「每千行缺陷数」制造虚假精度。
- **e 逃逸率**：本库无线上遥测。代理指标 = 上游 errata / 下游 issue 中「未被现有 oracle 提前捕获」的比例；每出现一次，先补 oracle 再修数据。
- **τ MTTR**：以「发现提交 → 修复提交」的 git 间隔计；D-01 为同一轮迭代内闭合。