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
| D-05 | 0.3.2 入口一致性审查（覆盖率到顶后转向） | `moon run cmd/main search "Grinning Face"` 命中多条，`find "Grinning Face"` 输出 `not found`；`find "grinning_face"` / `find "Rocket"` 同样失败——同名查询两条入口给出相反结论 | `get_by_name` 走 `name_hash` 精确键（大小写敏感、空格形态固定），`get_by_shortcode` 二分精确，而 `search` 走 `to_lower()` 子串；三条入口归一化策略各不相同（与 D-03 同类：观测口径不统一） | `search_index.mbt` 增 `normalize_name()`（小写 + `_`/`-`→空格）与惰性 `name_norm_hash()`；`get_by_name` 精确未命中回退归一哈希；`get_by_shortcode` 未命中用小写重查；补 4 条测试 + 4 个变异点（M47–M50） | `emoji_test.mbt`「大小写/分隔符宽容回退」；`cmd/main/cli_wbtest.mbt`「find 对大小写/下划线宽容」；`search_index_wbtest.mbt` 归一化单测 + 唯一性不变量 | fixed |
| D-06 | 0.3.2 变异矩阵回归（**工具门禁自身缺陷**） | 变异跑完后 `moon test` 在 `emoji_test.mbt:39` 以 `0xc0000409` 崩溃，`git diff` 显示 `query.mbt` 的 `pairs[mid].1` 变成 `pairs[0].1`——**变异体残留在源码里**，看起来像「刚改的代码把库弄坏了」，实为门禁工具破坏被测对象 | `scripts/mutation_test.mbtx` 的还原依赖「进程正常走到 `write_file(original)`」；进程被中断（超时/TaskOutput 掐断/关机）就永久残留，且脚本不校验还原结果，下一轮测试拿到的是变异体源码 | ① 写前日志 `_mut_journal.txt`：命中变异体前先落原文，还原后打 `== CLEAN ==`，下次启动检测到未清日志即自动还原并打印 `RECOVERED`；② 收尾对 10 个源文件逐字节比对启动快照，漂移即 `FATAL` 阻断；③ 打印 `restore verified: N files byte-identical to snapshot` | `scripts/mutation_test.mbtx`（journal + drift 自检）；`docs/TEST_REPORT.md` §3 变异矩阵说明 | fixed |
| D-07 | 0.3.2 变异单点复跑（M50） | M50 报 `ERROR (pattern occurrences=0, expect 1)`，而该分支确实存在——多行 `old_sub` 永远匹配不上 | 工作区 `extra.mbt`/`query.mbt`/`search_index.mbt` 为 CRLF（`core.autocrlf=true` 检出转换），`old_sub` 按 LF 书写，`count_occurrences` 逐字节比对失败 | 变异器在比对与替换前统一 `\r\n → \n`；恢复仍写回快照原始字节（收尾逐文件比对保证零漂移） | `scripts/mutation_test.mbtx`（`normalized` 归一 + 6 段区间复跑全 KILLED） | fixed |

## 口径说明

- **d 缺陷密度**：本表 D-01 属数据层（1 条 / 20k 行生成表），D-03 属语义边界；不按「每千行缺陷数」制造虚假精度。
- **e 逃逸率**：本库无线上遥测。代理指标 = 上游 errata / 下游 issue 中「未被现有 oracle 提前捕获」的比例；每出现一次，先补 oracle 再修数据。
- **τ MTTR**：以「发现提交 → 修复提交」的 git 间隔计；D-01 为同一轮迭代内闭合。