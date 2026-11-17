# Changelog

## 0.1.0 (2026-11-17)

首个公开发布版本。API 对齐 Rust `emojis` 0.9.1（Unicode 18.0）。

- 新增：核心 API——`iter` / `get`（FE0F 容忍）/ `get_by_shortcode` / `count`，`Emoji` 元数据（`name` / `group` / `emoji_version` / `unicode_version()` / `skin_tone()` / `skin_tones()` / `with_skin_tone()` / `shortcode()` / `shortcodes` / `utf8_bytes()` / `to_string()`）
- 新增：`Group`（9 变体，`iter` / `emojis` / `to_string`）与 `SkinTone`（26 变体，顺序编号与上游一致）
- 新增：`Version`（`new` 构造 + `Compare` 比较）
- 新增（`@since 0.1.0 moonbit` 增值 API）：`get_by_name` / `search` / `random` / `random_with`（chacha8 可复现）/ `iter_version_ge` / `Group::to_string` / `SkinTone::to_string`
- 新增：数据管线 `data/gen.mbtx`（单一事实源：上游 `src/gen/*.rs`，3963 emojis / 5399 glyph keys / 1913 shortcodes / 9 版本映射 / default_idxs）
- 新增：CLI `cmd/main`（`ls` / `search` / `find` / `show` / `count`）
- 新增：双语文档（可执行 doctest）、`docs/api_reference.md`、`docs/api_map.md`、rules/roadmap
- 质量：四目标（native/wasm-gc/js/wasm）`moon check --deny-warn` 零警告；32 项测试（黑盒+白盒+数据一致性不变量）四目标全过；质量门禁 94/100 优秀

## 数据来源与许可

- API 设计移植自 [emojis](https://github.com/rossmacarthur/emojis) 0.9.1（MIT OR Apache-2.0）
- Emoji 数据派生自 Unicode 18.0 emoji 数据（Unicode License v3）与 [gemoji](https://github.com/github/gemoji) v4.1.0（MIT）
