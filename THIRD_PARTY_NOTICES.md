# Third-Party Notices

walkzzz/emoji.mbt 依赖/派生以下第三方开源资产，在此致谢并披露。各资产归其各自作者所有。

| 组件 | 版本 | 许可证 | 用途 |
| --- | --- | --- | --- |
| [moonbitlang/core](https://github.com/moonbitlang/core) | 工具链内置 | Apache-2.0 | MoonBit 标准库（random / debug / utf8） |
| [moonbitlang/async](https://github.com/moonbitlang/async) | 0.22.9 | Apache-2.0 | 仅 `data/gen.mbtx` 与 `scripts/*.mbtx` 开发期脚本使用；运行时库不依赖 |
| [moonbitlang/x](https://github.com/moonbitlang/x) | 0.5.7 | Apache-2.0 | 仅 `data/gen.mbtx` 开发期脚本使用；运行时库不依赖 |
| [Rust emojis](https://github.com/rossmacarthur/emojis) | 0.9.1 | MIT OR Apache-2.0 | API 设计与数据生成逻辑的上游来源 |
| [Unicode emoji data](https://www.unicode.org/Public/emoji/) | 18.0 | Unicode License v3 | emoji 字符/版本/分组数据 |
| [gemoji](https://github.com/github/gemoji) | 4.1.0 | MIT | GitHub 短码数据 |

数据表 `data/emoji_data.mbt`、`data/index_data.mbt` 是上述数据源的派生作品，文件头保留生成器与出处声明。