## 变更内容

（一句话说明 + 对应 issue / API 清单）

## 验证

- [ ] `moon check --deny-warn --target all` 零警告
- [ ] `moon test --target native|js|wasm|wasm-gc` 全绿
- [ ] `moon fmt && moon info` 且 `.mbti` diff 已提交
- [ ] `moon run scripts/coverage_gate.mbtx` 通过（核心 >= 95%，库 >= 90%）
- [ ] `moon prove`（WSL/CI 通道）全 proved
- [ ] `moon run scripts/mutation_test.mbtx` 全 KILLED（或说明新增变异点）
- [ ] 文档口径已同步（README / TEST_REPORT / known-gaps / CHANGELOG）

## 说明

（破坏性变更 / 迁移指引 / 证据链）