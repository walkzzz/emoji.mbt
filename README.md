# walkzzz/emoji.mbt

![MoonBit](https://img.shields.io/badge/MoonBit-0.3.2-blue)
![tests](https://img.shields.io/badge/tests-125%20%C3%974%20targets-brightgreen)
![coverage](https://img.shields.io/badge/coverage-97.3%25%20(total)%20%2F%2099.7%25%20(core)-brightgreen)
![mutation](https://img.shields.io/badge/mutation-50%2F50%20KILLED-brightgreen)
![prove](https://img.shields.io/badge/prove-5%20goals%20proved-blueviolet)
![targets](https://img.shields.io/badge/targets-native%20%7C%20js%20%7C%20wasm%20%7C%20wasm--gc-informational)
![license](https://img.shields.io/badge/license-Apache--2.0-green)

✨ 纯 MoonBit 实现的 emoji 库：查询 emoji、访问元数据与 GitHub 短码、按 Unicode CLDR 顺序迭代全部 emoji。零 FFI，四目标（native / wasm-gc / js / wasm）支持。

API 设计移植自 Rust [`emojis`](https://github.com/rossmacarthur/emojis) 0.9.1，基于 Unicode 18.0 emoji 数据。

**[在线演示](https://walkzzz.github.io/emoji.mbt/)**：名称搜索 / 精确查询 / 肤色变体 / 随机 emoji，全部在浏览器内计算。

（英文版与可执行示例见 [README.mbt.md](README.mbt.md)，mooncakes 展示与 `moon test` 直接验证该文件。）

## 特性

- O(log n) 查询：按字符（接受未限定/最小限定输入）、gemoji 短码、CLDR 名称精确查询
- 丰富元数据：名称、分组、emoji 版本、Unicode 版本、肤色、短码
- CLDR 顺序全量迭代（仅默认肤色）与分组迭代；`iter()` 惰性求值
- 肤色家族：迭代全部变体（最多 26 种组合）或选择指定肤色
- MoonBit 增值 API（`@since 0.1.0 moonbit`）：`count` / `get_by_name` / `search` / `random` / `random_with` / `iter_version_ge` / `Group::to_string` / `SkinTone::to_string`
- 0.3.2：查询入口语义对齐——`get_by_name` 精确未命中时回退大小写/`_`/`-` 归一（`"Grinning_Face"` 命中 `grinning face`），`get_by_shortcode` 大小写不敏感；删除两处不可达去重分支（名称唯一性不变量保证）；变异矩阵扩到 50 点，全 KILLED
- 0.3.1：测试系统化——121 用例（含 19 条全量 oracle 与随机全范围断言）、46 点变异矩阵 100% 击杀、变更覆盖率/Flaky/缺陷台账门禁；修复 24 条索引错配（D-01）与生成器可复现性（D-02）
- 0.3.0：`Emoji::name` / `group` / `shortcodes` / `emoji_version` getter；`Version::to_string`；`Group::count`（O(1)）
- 0.3.0：`extract(text)` 文本提取（最长匹配，支持肤色/ZWJ/旗帜）；名称哈希 O(1)、search 预计算小写
- 内置 CLI：`ls` / `search` / `find` / `show` / `count`
- 可运行示例：`moon run examples/tour`

## 工程质量（可验证）

| 维度 | 实测证据 |
|------|----------|
| 测试 | **125/125**（native）；js / wasm / wasm-gc 同测试集全绿 |
| 测试层次 | 黑盒 + 白盒 + quickcheck 属性（固定 seed）+ CLI 渲染白盒 + README 可执行 doctest |
| 覆盖率 | 核心包 **99.7%**（289/290），库（含 CLI）**97.3%**（354/364）；硬门槛核心 ≥95%、库 ≥90%、变更覆盖 ≥80%、Flaky=0 |
| 变异测试 | **50/50 KILLED**（击杀率 100%，`scripts/mutation_test.mbtx`） |
| 形式化验证 | **5 goals proved**（`moon prove` + Z3 4.8.12；证明函数均被实现真实调用） |
| CI | check（四目标 deny-warn）/ contract（.mbti 漂移）/ prove / native 三平台矩阵 / 便携三目标 / coverage / 手动 mutation |
| 基准（native release） | glyph 340 ns · 名称哈希 190 ns · search("face") 130 µs · extract 69 µs · 分组计数 94 ns · 26 肤色族 6.95 µs |

证据详情：[docs/TEST_REPORT.md](docs/TEST_REPORT.md) · [docs/GATE_REPORT.md](docs/GATE_REPORT.md) · [docs/known-gaps.md](docs/known-gaps.md) · [docs/architecture.md](docs/architecture.md) · [docs/performance.md](docs/performance.md) · [docs/comparison.md](docs/comparison.md) · [docs/assessment.md](docs/assessment.md)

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
| `iter()` | `iter()` | 全量迭代，CLDR 顺序，仅默认肤色（惰性） |
| `get(s)` | `get(s)` | O(log n) 按字符查询，容忍缺 FE0F |
| `get_by_shortcode(s)` | `get_by_shortcode(s)` | O(log n) 按短码查询 |
| `count()` | — | 默认子集总数 |
| `get_by_name(name)` | — | 名称查询：精确命中 O(1)；未命中回退大小写 / `_` / `-` 归一（0.3.2） |
| `search(term)` | — | 名称子串搜索（预计算小写，130 µs） |
| `extract(text)` | — | 从文本提取全部 emoji（最长匹配，0.3.0） |
| `random()` / `random_with(r)` | — | 随机取一个（chacha8 可复现） |
| `iter_version_ge(v)` | — | 按 Unicode 版本过滤 |

### `Emoji`

| 成员 | 上游 | 说明 |
|------|------|------|
| `glyph` | `as_str()` | emoji 本体字符串 |
| `name()` | `name()` | CLDR 名称（0.3.0 getter） |
| `emoji_version()` | `emoji_version()` | UTS #51 版本（0.3.0 getter） |
| `unicode_version()` | `unicode_version()` | 派生 Unicode 版本 |
| `group()` | `group()` | CLDR 分组（0.3.0 getter） |
| `skin_tone()` | `skin_tone()` | 当前肤色 |
| `skin_tones()` | `skin_tones()` | 迭代整个肤色家族 |
| `with_skin_tone(t)` | `with_skin_tone()` | 选择指定肤色 |
| `shortcode()` / `shortcodes()` | `shortcode()` / `shortcodes()` | 首码 / 全部短码（0.3.0） |
| `utf8_bytes()` | `as_bytes()` | UTF-8 编码字节 |
| `to_string()` | `Display` | 返回本体 |

`Group`（9 变体）、`SkinTone`（26 变体）、`Version` 与上游枚举/结构的顺序和编号完全一致。

## 示例

完整功能巡览（查询 / 分组 / 搜索 / 肤色 / 版本过滤 / 文本提取）：

```bash
moon run examples/tour
```

```text
lookup: 🐿️ = chipmunk (group=AnimalsAndNature)
shortcode: rocket -> 🚀
food: 🍇🍈🍉🍊🍋
search: 4 hit(s), first=😀
skin family: 6 variants; MediumDark=👋🏾
unicode >= 16.0: 25 emoji (total 1923)
utf8 bytes: 4
extract: I ❤️ 🚀 -> 2 emoji
```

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

## FAQ

**为什么 `get("🐿")` 返回带 VS16 的 `"🐿️"`？**
数据表存储完全限定序列；未限定/最小限定输入在生成期完成归一，因此查询恒返回完全限定 emoji。

**为什么 `count()` 是 1923，而 `emojis_glyphs` 有 3963 条？**
3963 条包含全部肤色变体记录；`count()` / `iter()` 暴露默认肤色子集（1923），按 CLDR 顺序排列。

**支持哪些目标？**
native / js / wasm / wasm-gc 共用一份纯 MoonBit 实现——零 FFI、无目标条件编译。

**`search` 为什么相对慢（约 130 µs）？**
对 1923 个名称做 O(n) 子串扫描，但复用预计算的小写名称（0.3.0），避免每次 1,923 次 lowercase 分配；
trigram 倒排索引是 0.4.0 候选（见 [docs/known-gaps.md](docs/known-gaps.md) GAP-4）。

**新增 emoji / 升级 Unicode 怎么做？**
更新上游数据后 `moon run data/gen.mbtx` 重新生成，再跑全量门禁（`moon test` + 覆盖率门槛 + 变异矩阵）。禁止手改 `data/*.mbt`。

## 开发与门禁

```bash
moon check --deny-warn --target all   # 四目标零警告
moon test --target native             # 全量测试
moon run scripts/coverage_gate.mbtx   # 覆盖率门槛（核心 ≥95% / 库 ≥90%）
moon run scripts/mutation_test.mbtx   # 变异矩阵（50/50 KILLED，慢）
node scripts/check_pages.mjs          # 展示页门禁（10 导出 + 语义 + 页面）
bash scripts/local_ci.sh --quick      # 本地 CI（含 prove）
```

贡献流程见 [CONTRIBUTING.md](CONTRIBUTING.md)，安全披露见 [SECURITY.md](SECURITY.md)，已知边界见 [docs/known-gaps.md](docs/known-gaps.md)。

## 数据来源与许可

- API 设计移植自 [emojis](https://github.com/rossmacarthur/emojis) 0.9.1（MIT OR Apache-2.0）
- Emoji 数据派生自 Unicode 18.0 emoji 数据（Unicode License v3）与 [gemoji](https://github.com/github/gemoji) v4.1.0（MIT），经由上游生成表物化
- 数据再生成：`moon run data/gen.mbtx`（单一事实源：上游 `src/gen/*.rs`）
- 第三方披露见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)

## License

Apache-2.0