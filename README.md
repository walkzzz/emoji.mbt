# walkzzz/emoji.mbt

纯 MoonBit 实现的 emoji 库：O(log n) 查询 emoji、访问元数据与 GitHub 短码、按 Unicode CLDR 顺序迭代全部 emoji。四目标（native / wasm-gc / js / wasm）零 FFI 支持。

> API 设计移植自 Rust [`emojis`](https://github.com/rossmacarthur/emojis) 0.9.1（Unicode 18.0）。

## 状态

开发中（Sprint 路线见 [docs/roadmap.md](docs/roadmap.md)，API 对齐地图见 [docs/api_map.md](docs/api_map.md)）。0.1.0 未发布。

## 数据来源与许可

- API 设计移植自 [emojis](https://github.com/rossmacarthur/emojis)（MIT OR Apache-2.0）
- Emoji 数据派生自 Unicode 18.0 emoji 数据（Unicode License v3）与 [gemoji](https://github.com/github/gemoji) v4.1.0（MIT）

## License

Apache-2.0
