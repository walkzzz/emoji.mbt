# walkzzz/emoji.mbt — 上游 API 对齐地图（S0 盘点产出）

> 上游锁定：**emojis 0.9.1**（https://github.com/rossmacarthur/emojis ，docs.rs 2026-10-17 发布）
> 依据：docs.rs API 文档 + `lib.rs` 全 744 行源码（2026-11-17 抓取）
> 数据规范：**Unicode 18.0** + gemoji v4.1.0 短码
> 上游许可：`(MIT OR Apache-2.0) AND Unicode-3.0`

## 1. 上游公开 API 全集（源码实证，非推测）

### 1.1 顶层函数（仅 3 个）

| 上游 | 签名 | 语义 | MoonBit 对应 |
|------|------|------|--------------|
| `iter()` | `-> impl Iterator<Item = &'static Emoji>` | 全量迭代，按 Unicode CLDR 顺序，**排除非默认肤色** | `iter() : Iter[Emoji]` |
| `get(s)` | `(&str) -> Option<&'static Emoji>` | O(1) 按字符查询；传入未限定/minimally qualified 版本返回 fully qualified 结果 | `get(s: String) -> Emoji?` |
| `get_by_shortcode(s)` | `(&str) -> Option<&'static Emoji>` | O(1) 按 gemoji 短码查询 | `get_by_shortcode(s: String) -> Emoji?` |

### 1.2 `Emoji` 结构体（impl 区间 lib.rs:272-518 全览，共 11 个方法）

| 上游方法 | 签名 | 语义 | MoonBit 对应 |
|----------|------|------|--------------|
| `as_str()` | `-> &str` | emoji 本体字符串 | 字段 `glyph : String` |
| `as_bytes()` | `-> &[u8]` | UTF-8 字节 | 方法 `utf8_bytes() : Bytes`（运行时 `@utf8.encode(glyph)`，不进静态表） |
| `name()` | `-> &str` | CLDR 名称 | 字段 `name : String` |
| `emoji_version()` | `-> EmojiVersion` | UTS#51 版本（0.6~18.0） | 字段 `emoji_version : Version` |
| `unicode_version()` | `-> UnicodeVersion` | Unicode 版本（由 emoji_version 派生，上游 gen::unicode_version） | 方法 `unicode_version() : Version` |
| `group()` | `-> Group` | 分组 | 字段 `group : Group` |
| `skin_tone()` | `-> Option<SkinTone>` | 当前肤色（不适用的 emoji 为 None） | 方法 `skin_tone() -> SkinTone?` |
| `skin_tones()` | `-> Option<impl Iterator>` | 自身及全部肤色变体（单数据对=26 个） | 方法 `skin_tones() -> Iter[Emoji]?` |
| `with_skin_tone(t)` | `(SkinTone) -> Option<&Self>` | 取指定肤色变体 | 方法 `with_skin_tone(t: SkinTone) -> Emoji?` |
| `shortcode()` | `-> Option<&str>` | 首个 gemoji 短码 | 方法 `shortcode() -> String?` |
| `shortcodes()` | `-> impl Iterator<&str>` | 全部短码 | 方法 `shortcodes() -> Iter[String]` |

**注意**：0.9.1 **没有** `subgroup()/keywords()/id()/variants()/base()/glyph()/is_glyph()/is_skin_tone_base()/search()`——这些是旧版本或他库 API，不在对齐范围。S4/S5 的对应任务以本表为准修正。

### 1.3 枚举与常量

| 上游 | 内容 | MoonBit 对应 |
|------|------|--------------|
| `Group` | 9 变体：`SmileysAndEmotion, PeopleAndBody, AnimalsAndNature, FoodAndDrink, TravelAndPlaces, Activities, Objects, Symbols, Flags`；方法 `iter()`（全部组）、`emojis()`（组内 emoji，按 CLDR 连续区间实现） | `pub(all) enum Group` + `Group::iter()` + `Group::emojis()` |
| `SkinTone` | 26 变体，**显式编号**：`Default=0, Light=1, MediumLight=2, Medium=3, MediumDark=4, Dark=5`，其后 20 个组合 `XAndY`（按 (X,Y) 字典序连续编号 6..=25） | `pub(all) enum SkinTone`（保持相同语义顺序，内部用 Int 编号索引变体表） |
| `UnicodeVersion` / `EmojiVersion` | `{major, minor}` + `new/major/minor` | `pub(all) struct Version { major : Int, minor : Int }`（两版本结构相同，合并为一个类型 + 两个构造函数语义；派生 `Compare`/`Show`） |
| `UNICODE_VERSION` | 常量（18.0） | `let unicode_version : Version` |

### 1.4 上游内部数据结构（MoonBit 直接复刻的核心设计）

```
Emoji.skin_tone : Option<(id: u16, n: u8, tone: SkinTone)>
```

- `id` = 该 emoji 的默认肤色版本在 EMOJIS 数组中的下标，`n` = 连续变体个数
- **基础版与全部肤色变体在数组中连续排列，顺序即 SkinTone 枚举序**（lib.rs:462-471 注释确认）
- `skin_tones()` = `EMOJIS[i .. i+n]`；`with_skin_tone(t)` = `EMOJIS[i + t as usize]`
- `iter()` 过滤条件：`skin_tone is None 或 Some(Default)`

MoonBit 复刻：静态表 `Array[Emoji]`（或每字段平行数组），`Emoji` 内部字段 `base_idx : Int`, `variant_n : Int`，运行时逻辑与上游逐行对应。

### 1.5 `get()` 的 FE0F 兼容行为（lib.rs:693-727）

传入未限定（unqualified）或最小限定（minimally qualified）序列（如 `"🐿"`）返回完全限定（fully qualified，如 `"🐿️"`）的 Emoji。生成期需建立**双映射**：fully-qualified → idx、去 FE0F 变体 → idx（alt map），运行时 `get()` 先查主表再查 alt 表。

## 2. 数据管线设计（S2 依据）

**单一事实源：emojis 0.9.1 的 `src/gen.rs`**（生成产物，含 EMOJIS 数组 + 两个 phf map）。

- 获取：`https://docs.rs/crate/emojis/0.9.1/source/src/gen.rs`（或 GitHub raw trunk 分支）
- 理由：与上游数据 100% 一致（name/CLDR 顺序/emoji_version/肤色 id+n/短码全部物化），免去重新实现 emoji-test.txt + CLDR + gemoji 三源合并解析；一致性测试可直接对齐上游 tests/
- 许可链：gen.rs 数据派生自 emoji-test.txt（Unicode-3.0）+ gemoji（MIT）+ crate（MIT OR Apache-2.0）；本项目数据表同样注明三源致谢
- gen.rs 数据形态（Rust 字面量，可逐行解析）：

```rust
pub static EMOJIS: [Emoji; N] = [ Emoji { emoji: "😀", name: "grinning face", emoji_version: EmojiVersion::new(0, 6), group: Group::SmileysAndEmotion, skin_tone: Some((0u16, 6u8, SkinTone::Default)), shortcodes: Some(&["grinning"]) }, ... ];
pub static unicode::MAP: phf::Map<&str, u16> = phf_map! { "😀" => 0u16, ... };
pub static shortcode::MAP: phf::Map<&str, u16> = phf_map! { "grinning" => 0u16, ... };
```

- 转换器：`data/gen.mbtx`（agent 自动化 exclusively .mbtx）读 gen.rs → 生成 `data/emoji_data.mbt`（EMOJIS 表）+ `data/index_data.mbt`（glyph→idx 线性/有序数组二分、shortcode→idx 有序数组二分；MoonBit 无编译期 phf，O(1) map 用生成期排序 + 运行时二分实现，或直接物化 `Map` 字面量——体积换速度，S2 决策点）
- 皮肤色编号依赖 SkinTone 枚举序：变体在数组中的顺序天然按 SkinTone 枚举序排列，`with_skin_tone` 直接用 `tone_idx` 索引

## 3. 标准库验证结论（S0 探针实证，moonc v0.10.20）

### 3.1 可直接使用 ✓

| API | 用途 |
|-----|------|
| `String::to_lower / to_upper / contains / split / trim / has_prefix / has_suffix / compare / get_char / char_length / length` | 查询与 search |
| `str[:]` 切片 | 子串（`substring` 已弃用） |
| `s[i]`（UTF-16 单元，UInt16）与 `for c in s`（Char 安全迭代） | 码点处理 |
| `Char::to_int` / `Int::to_char`（safe）/ `Int::unsafe_to_char` | 码点转换（`Char::from_int` 已弃用） |
| `Map([], capacity=N)` + `set/get/contains` | 索引表（`Map::new()` 已弃用） |
| `Iter::filter / collect / count / take` | 迭代语义 |
| `@random.Rand`：`Rand::Rand()`、`Rand::chacha8(seed? : Bytes)`、`int(limit?)`、`shuffle(n, swap_fn)` | `random()` 增值 API（chacha8 带 seed → 四目标序列一致） |
| `@utf8.encode/decode`（需 import `moonbitlang/core/encoding/utf8`） | `utf8_bytes()` |

### 3.2 弃用清单（一票禁用，R13 warning 治理依据）

| 弃用 | 替代 |
|------|------|
| `substring(start=, end=)` | `str[:]` |
| `starts_with` / `ends_with` | `has_prefix` / `has_suffix` |
| `Map::new()` | `Map([], capacity=N)` |
| `Char::from_int` | `Int::to_char` |

## 4. MoonBit 版增值 API（明确标注：非上游，MoonBit 独有）

| API | 语义 |
|-----|------|
| `count() : Int` | 全量 emoji 数（含默认肤色；= iter().count()，物化为常量） |
| `random() : Emoji?` / `random_with(r: @random.Rand)` | 随机取一个（chacha8 seed 保证四目标一致） |
| `Group::to_string()` / `SkinTone::to_string()` | 人类可读名（上游仅 derive Debug；命名遵循上游 Debug 输出，如 `"SmileysAndEmotion"` / `"Medium"`） |
| `get_by_name(name)` / `search(term)` | name 查找/子串查找（**上游 0.9.1 无此 API，标 @since 0.1.0 moonbit**）；0.3.0 起名称哈希 O(1)、search 预计算小写；0.3.2 起 `get_by_name` 未命中回退归一化哈希，与 `search` 语义对齐 |
| `iter_version_ge(v)` / 按 Unicode 版本过滤 | 上游文档推荐用 `unicode_version() < ...` 过滤，MoonBit 版提供直接方法 |
| `Emoji::name` / `group` / `shortcodes` / `emoji_version` | 元数据 getter（0.3.0；字段仍私有） |
| `Version::to_string()` | `"16.0"`（0.3.0） |
| `Group::count()` | 分组默认子集计数（O(1) 预计算，0.3.0） |
| `extract(text)` | 从文本提取全部 emoji（最长匹配；肤色/ZWJ/旗帜，0.3.0） |

## 5. MoonBit 版 `Emoji` 类型设计（对外只读，对齐上游"不提供构造器"）

```text
pub struct Emoji {          // pub（外部只读，不可构造）
  glyph : String            // 上游 as_str/emoji
  name : String             // 上游 name()
  emoji_version : Version   // 上游 emoji_version()
  group : Group             // 上游 group()
  base_idx : Int            // 内部：默认肤色版下标
  variant_n : Int           // 内部：连续变体数（1=无肤色族）
  tone_idx : Int            // 内部：当前肤色序号（-1 = 不适用）
  shortcodes : Array[String] // 内部：gemoji 短码（可为空数组）
}
```

公开方法：`unicode_version() / skin_tone() / skin_tones() / with_skin_tone() / shortcode() / shortcodes() / utf8_bytes() / to_string()`。

## 6. S0 决议

1. API 面以 **0.9.1 源码实证**为准，S3-S5 任务书按本文修正（原计划中 subgroup/keywords/by_alias 撤销，search/get_by_name 降级为增值 API）
2. 数据管线改道：**gen.rs 单一事实源**（放弃自解析 emoji-test.txt + CLDR 合并管线）
3. 标准库弃用 API 全集已锁定，编码期禁用
4. moon 工具链 0.1.20261104 / moonc v0.10.20 确认可用
