# 质量状态向量（自动采集）

> 生成时间 2026-12-09T14:28:32.876Z · commit `78d1772`（工作区有未提交改动） · 工具链 `moon 0.1.20261126 (ccd306a 2026-11-26)`
> 采集：`node scripts/metrics.mjs`（理论见 `docs/test-strategy.md` §L2）

## 状态向量 S(t)

| 分量 | 含义 | 实测 | 门禁 | 判定 |
| --- | --- | --- | --- | --- |
| p | 测试通过率 | 125/125 | 100% | PASS |
| cΔ | 变更覆盖率 | 16/16 = 100.0% | >= 80% | PASS |
| tfb | 反馈时长（全量 native） | 368 ms | 记录趋势 | — |
| f | 不稳定用例率 | 0/2 | 0 | PASS |

d（缺陷密度）、e（逃逸率）、τ（MTTR）来自 `docs/defect-ledger.md`，由 `node scripts/check_ledger.mjs` 校验关联用例存在性。

## 覆盖率（逐文件）

| 文件 | 分层 | 覆盖 / 总行 | 覆盖率 |
| --- | --- | --- | --- |
| api_extra.mbt | core | 26/26 | 100.0% |
| cmd/main/main.mbt | cli | 65/74 | 87.8% |
| data/emoji_data.mbt | generated | 0/0 | 100.0% |
| data/index_data.mbt | generated | 0/0 | 100.0% |
| emoji.mbt | core | 15/15 | 100.0% |
| examples/tour/main.mbt | demo | 0/24 | 0.0% |
| extra.mbt | core | 23/24 | 95.8% |
| extract.mbt | core | 26/26 | 100.0% |
| group.mbt | core | 27/27 | 100.0% |
| playground/playground.mbt | demo | 0/91 | 0.0% |
| query.mbt | core | 25/25 | 100.0% |
| search_index.mbt | core | 39/39 | 100.0% |
| skin.mbt | core | 103/103 | 100.0% |
| verify/core.mbt | verify | 5/5 | 100.0% |

核心（root + verify）**289/290 = 99.7%**；库（含 CLI）**354/364 = 97.3%**。

## 变更覆盖率明细

| 文件 | 变更行覆盖 / 变更行 |
| --- | --- |
| extra.mbt | 3/3 |
| query.mbt | 6/6 |
| search_index.mbt | 7/7 |

## 门禁

- PASS — 通过率 = 100%：125/125
- PASS — 核心覆盖率 >= 95%：289/290 = 99.7%
- PASS — 库覆盖率 >= 90%：354/364 = 97.3%
- PASS — 变更覆盖率 >= 80%（base HEAD~1）：16/16 = 100.0%
- PASS — 不稳定用例率 = 0：0/2 次运行失败

总体：**PASS**
