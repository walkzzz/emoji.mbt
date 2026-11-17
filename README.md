# walkzzz/emoji.mbt

✨ 纯 MoonBit 实现的 emoji 库：查询 emoji、访问元数据与 GitHub 短码、按 Unicode CLDR 顺序迭代全部 emoji。零 FFI，四目标（native / wasm-gc / js / wasm）支持。

API 设计移植自 Rust [`emojis`](https://github.com/rossmacarthur/emojis) 0.9.1，基于 Unicode 18.0 emoji 数据。

（英文版与可执行示例见 [README.mbt.md](README.mbt.md)，mooncakes 展示与 `moon test` 直接验证该文件。）

## 特性

- O(log n) 查询：按字符（接受未限定/最小限定输入）、gemoji 短码、CLDR 名称精确查询
- 丰富元数据：名称、分组、emoji 版本、Unicode 版本、肤色、短码
- CLDR 顺序全量迭代（仅默认肤色）与分组迭代
- 肤色家族：迭代全部变体（最多 26 种组合）或选择指定肤色
- MoonBit 增值 API（`@since 0.1.0 moonbit`）：`count` / `get_by_name` / `search` / `random` / `random_with` / `iter_version_ge` / `Group::to_string` / `SkinTone::to_string`
- 内置 CLI：`ls` / `search` / `find` / `show` / `count`

## 快速上手

```bash
moon add walkzzz/emoji.mbt
```

```moonbit
test "lookup" {
  let rocket = @emoji.get("🚀").unwrap()
  assert_eq(rocket.glyph, "🚀")
  assert_eq(rocket.name, "rocket")
  assert_eq(rocket.shortcode(), Some("rocket"))
}
```

未限定输入自动归一为完全限定版本：

```moonbit
test "unqualified" {
  assert_eq(@emoji.get("🐿").unwrap().glyph, "🐿️")
}
```

肤色家族连续排列，可整体迭代或按需选择：

```moonbit
test "skin tones" {
  let hands = @emoji.get("🙌🏼").unwrap()
  let tones = hands.skin_tones().unwrap().collect()
  assert_eq(tones[0].glyph, "🙌")
  assert_eq(tones[5].glyph, "🙌🏿")
  assert_eq(hands.with_skin_tone(@emoji.MediumDark).unwrap().glyph, "🙌🏾")
}
```

## API 速览

### 顶层函数

| MoonBit | 上游 | 说明 |
|---------|------|------|
| `iter()` | `iter()` | 全量迭代，CLDR 顺序，仅默认肤色 |
| `get(s)` | `get(s)` | O(log n) 按字符查询，容忍缺 FE0F |
| `get_by_shortcode(s)` | `get_by_shortcode(s)` | O(log n) 按短码查询 |
| `count()` | — | 默认子集总数 |
| `get_by_name(name)` | — | CLDR 名称精确查询 |
| `search(term)` | — | 名称大小写不敏感子串搜索 |
| `random()` / `random_with(r)` | — | 随机取一个（chacha8 可复现） |
| `iter_version_ge(v)` | — | 按 Unicode 版本过滤 |

### `Emoji`

| 成员 | 上游 | 说明 |
|------|------|------|
| `glyph` | `as_str()` | emoji 本体字符串 |
| `name` | `name()` | CLDR 名称 |
| `emoji_version` | `emoji_version()` | UTS #51 版本 |
| `unicode_version()` | `unicode_version()` | 派生 Unicode 版本 |
| `group` | `group()` | CLDR 分组 |
| `skin_tone()` | `skin_tone()` | 当前肤色 |
| `skin_tones()` | `skin_tones()` | 迭代整个肤色家族 |
| `with_skin_tone(t)` | `with_skin_tone()` | 选择指定肤色 |
| `shortcode()` / `shortcodes` | `shortcode()` / `shortcodes()` | GitHub 短码 |
| `utf8_bytes()` | `as_bytes()` | UTF-8 编码字节 |
| `to_string()` | `Display` | 返回本体 |

`Group`（9 变体）、`SkinTone`（26 变体）、`Version` 与上游枚举/结构的顺序和编号完全一致。

## CLI

```bash
moon run cmd/main count          # 总数与分组统计
moon run cmd/main ls Flags       # 列出某分组
moon run cmd/main find rocket    # 字符/短码/名称组合查询
moon run cmd/main show "🐿"      # 完整元数据（容忍缺 FE0F）
moon run cmd/main search grin    # 名称子串搜索
```

实测示例：

```text
$ moon run cmd/main find rocket
glyph: 🚀
name: rocket
group: TravelAndPlaces
emoji_version: 0.6
unicode_version: 6.0
skin_tone: n/a
shortcode: rocket

$ moon run cmd/main count
total: 1923
SmileysAndEmotion: 172
PeopleAndBody: 390
AnimalsAndNature: 161
FoodAndDrink: 132
TravelAndPlaces: 221
Activities: 85
Objects: 268
Symbols: 224
Flags: 270
```

## 数据来源与许可

- API 设计移植自 [emojis](https://github.com/rossmacarthur/emojis) 0.9.1（MIT OR Apache-2.0）
- Emoji 数据派生自 Unicode 18.0 emoji 数据（Unicode License v3）与 [gemoji](https://github.com/github/gemoji) v4.1.0（MIT），经由上游生成表物化
- 数据再生成：`moon run data/gen.mbtx`（单一事实源：上游 `src/gen/*.rs`）

## License

Apache-2.0
