# walkzzz/emoji.mbt API Reference

> 0.3.0（getter / extract / 预计算索引；0.1.0 已于 2026-11-17 发布）· 上游对齐基准：Rust `emojis` 0.9.1（Unicode 18.0）
> 标注 `moonbit` 的条目为 MoonBit 增值 API，非上游 API 面。
> 形式化：`verify/` 包 5 goals proved（WSL + Z3），证明函数均被实现真实调用。

## 顶层函数

### `pub fn iter() -> Iter[Emoji]`

迭代全部 emoji。按 Unicode CLDR 顺序，仅含默认肤色版本（或无肤色族）。上游 `iter()`。

### `pub fn get(s : String) -> Emoji?`

按 emoji 字符查询，O(log n)。传入未限定（unqualified）或最小限定（minimally qualified）序列时返回完全限定（fully qualified）版本。上游 `get()`。

### `pub fn get_by_shortcode(s : String) -> Emoji?`

按 gemoji 短码查询，O(log n)。上游 `get_by_shortcode()`。精确未命中时用小写重查一次（0.3.2 起大小写不敏感）。

### `pub fn count() -> Int32` `moonbit`

默认肤色子集 emoji 总数（1923 @ Unicode 18.0）。

### `pub fn get_by_name(name : String) -> Emoji?` `moonbit`

按 CLDR 名称查询（默认肤色子集）；同名时返回 CLDR 顺序第一个。精确命中走 O(1) 名称哈希；未命中时回退到「小写 + `_`/`-` → 空格」的归一化哈希（0.3.2 起），故 `"Grinning_Face"` / `"grinning face"` 等写法均命中。

### `pub fn search(term : String) -> Array[Emoji]` `moonbit`

按名称大小写不敏感子串搜索（默认肤色子集，CLDR 顺序）。

### `pub fn random() -> Emoji?` / `pub fn random_with(r : @random.Rand) -> Emoji?` `moonbit`

随机取一个默认肤色 emoji。`random_with` 传入确定性随机源（如 `@random.Rand::chacha8(seed=...)`，seed 必须为 32 字节）时完全可复现。

### `pub fn iter_version_ge(v : Version) -> Iter[Emoji]` `moonbit`

迭代 Unicode 版本 >= `v` 的默认肤色 emoji（CLDR 顺序）。

## `Emoji`

只读结构体（外部不可构造，对齐上游"不提供构造器"策略）。

### 字段

| 字段 | 类型 | 说明 | 上游对应 |
|------|------|------|---------|
| `glyph` | `String` | emoji 本体 | `as_str()` |
| `name` | `String` | CLDR 名称 | `name()` |
| `emoji_version` | `Version` | UTS #51 版本 | `emoji_version()` |
| `group` | `Group` | 分组 | `group()` |
| `base_idx` | `Int32` | 内部：默认肤色版下标（-1 = 无肤色族） | — |
| `variant_n` | `Int32` | 内部：肤色族大小（1 = 无变体；26 = 双人对） | — |
| `tone_idx` | `Int32` | 内部：当前肤色序号（-1 = 不适用） | — |
| `shortcodes` | `Array[String]` | gemoji 短码（可为空数组） | `shortcodes()` |

### 方法

| 方法 | 返回 | 说明 | 上游对应 |
|------|------|------|---------|
| `to_string()` | `String` | 返回 `glyph` | `Display` |
| `unicode_version()` | `Version` | 由 emoji_version 派生 | `unicode_version()` |
| `skin_tone()` | `SkinTone?` | 当前肤色；不适用为 None | `skin_tone()` |
| `skin_tones()` | `Iter[Emoji]?` | 整个肤色家族（从默认版开始） | `skin_tones()` |
| `with_skin_tone(t : SkinTone)` | `Emoji?` | 指定肤色变体 | `with_skin_tone()` |
| `shortcode()` | `String?` | 首个短码 | `shortcode()` |
| `utf8_bytes()` | `Bytes` | UTF-8 编码字节 | `as_bytes()` |

## `Group`（9 变体）

`pub(all) enum Group { SmileysAndEmotion, PeopleAndBody, AnimalsAndNature, FoodAndDrink, TravelAndPlaces, Activities, Objects, Symbols, Flags }`

- `Group::iter() -> Iter[Group]` — 全部分组（上游 `Group::iter()`）
- `Group::emojis(self) -> Iter[Emoji]` — 组内 emoji（CLDR 顺序，默认肤色；上游 `Group::emojis()`）
- `Group::to_string(self) -> String` — 人类可读名 `moonbit`

## `SkinTone`（26 变体）

`pub(all) enum SkinTone { Default, Light, MediumLight, Medium, MediumDark, Dark, LightAndMediumLight, ..., DarkAndMediumDark }`

编号语义与上游一致（Default=0 … DarkAndMediumDark=25）；数据表中肤色族按此顺序连续排列。

- `SkinTone::to_string(self) -> String` — 人类可读名 `moonbit`

## `Version`

`pub(all) struct Version { major : Int32, minor : Int32 }`，derive `Compare` / `Eq` / `Debug`。

- `Version::new(major, minor) -> Version` — 构造（上游 `UnicodeVersion::new` / `EmojiVersion::new`）
- 支持 `<` / `>=` 等比较运算（`Compare`）
- `Version::to_string(self) -> String` — `"16.0"`（0.3.0）

## 0.3.0 新增

| API | 签名 | 说明 |
|---|---|---|
| `Emoji::name` | `(Self) -> String` | CLDR 名称 getter |
| `Emoji::group` | `(Self) -> Group` | 分组 getter |
| `Emoji::shortcodes` | `(Self) -> Array[String]` | 全部短码（副本） |
| `Emoji::emoji_version` | `(Self) -> Version` | UTS #51 版本 getter |
| `Group::count` | `(Self) -> Int32` | 分组默认子集计数（O(1)，首次预计算） |
| `extract` | `(String) -> Array[Emoji]` | 文本提取，最长 16 字符匹配 |
| `get_by_name` | `(String) -> Emoji?` | 0.3.0 起 O(1) 名称哈希；0.3.2 起未命中回退大小写 / `_` / `-` 归一 |

语义说明：`extract` 跳过非 emoji 文本；相邻 emoji 不重叠；肤色/ZWJ 序列按具体 glyph 返回。

## CLI（`cmd/main`）

| 命令 | 说明 |
|------|------|
| `ls [group]` | 列出全部 / 指定分组 emoji |
| `search <term>` | 名称子串搜索 |
| `find <query>` | glyph → 短码 → 名称 链式查询 |
| `show <glyph>` | 完整元数据（容忍缺 FE0F） |
| `count` | 总数 + 分组统计 |

## 契约稳定性说明

- 对外 API 面与上游 `emojis` 0.9.1 一致；破坏性变更仅在主版本升级时发生并公示迁移方案
- 增值 API 均标注 `@since 0.1.0 moonbit`；0.3.0 新增 API 标注 above
- 0.2.0 → 0.3.0 仅新增；`search` / `get_by_name` 结果与旧实现逐项一致（白盒对比测试）
- 契约 diff 工具：`moon info`（对比 `.mbti`）
