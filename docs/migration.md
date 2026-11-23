# 迁移指南

> 面向 Rust `emojis` / Python `emoji` / Node `node-emoji` 使用者。目标：保留语义，改最小。

## 1. 从 Rust `emojis` 0.9.1 迁移

```rust
// Rust
let e = emojis::get("🚀").unwrap();
println!("{}", e.name());              // rocket
println!("{:?}", e.shortcode());       // Some("rocket")
for e in emojis::iter().take(3) { ... }
```
```moonbit
// MoonBit
let e = @emoji.get("🚀").unwrap()
println(e.name())
println(e.shortcode())
for e in @emoji.iter().take(3) { ... }
```

| Rust | MoonBit |
|---|---|
| `emojis::get(s)` | `@emoji.get(s)` |
| `get_by_shortcode(s)` | `get_by_shortcode(s)` |
| `Emoji::as_str()` | `Emoji::to_string()` |
| `Emoji::name()` | `Emoji::name()` |
| `Emoji::shortcode()` | `Emoji::shortcode()`（首码） |
| `Emoji::shortcodes()` | `Emoji::shortcodes()`（0.3.0） |
| `Emoji::group()` | `Emoji::group()`（0.3.0） |
| `Emoji::emoji_version()` | `Emoji::emoji_version()`（0.3.0） |
| `Emoji::unicode_version()` | `unicode_version()` |
| `Group::iter()` / `Group::emojis()` | 同名 |
| `SkinTone` / `with_skin_tone` | 同名 |
| `iter_version_ge(Version)` | 同名 |

语义差异：未命中返回 `None`（Rust `Option` 一致）；无 panic 路径；`Emoji` 不可外部构造。

## 2. 从 Python `emoji` 迁移

Python 常用 `emojize` / `demojize` / `emoji_list`：

```python
import emoji
emoji.emojize(":rocket:")          # 🚀
emoji.demojize("🚀")               # :rocket:
emoji.emoji_list("I ❤️ 🚀")        # 2 项
```
```moonbit
@emoji.get_by_shortcode("rocket")   // 🚀
@emoji.get("🚀").unwrap().shortcode() // Some("rocket")
@emoji.extract("I ❤️ 🚀")           // 2 个 Emoji
```

映射：

| Python | MoonBit |
|---|---|
| `emoji.emojize(shortcode)` | `get_by_shortcode` |
| `emoji.demojize(glyph)` | `shortcode()`（首码；全量用 `shortcodes()`） |
| `emoji.emoji_list(text)` | `extract(text)` |
| `emoji.is_emoji(ch)` | `extract(ch).length() > 0` |

差异：不做别名替换（`thumbsup`/`+1` 属于 gemoji 别名，本项目只暴露生成数据中的短码）。

## 3. 从 Node `node-emoji` 迁移

| node-emoji | MoonBit |
|---|---|
| `get(name)` | `get_by_name` / `get_by_shortcode` |
| `has(name)` | `get_by_shortcode(name) is Some(_)` |
| `emojify(text)` | `get_by_shortcode` 循环替换（或 `extract` 取回 glyph） |
| `search(text)` | `search(text)` |
| `unemojify` | `extract` 后取 `to_string()` |

## 4. 迁移步骤

1. 引入依赖：`moon add walkzzz/emoji.mbt@0.3.0`。
2. 把短码/名称查询映射到 `get_by_shortcode` / `get_by_name`（O(1) 哈希）。
3. 文本中的 emoji 提取改用 `extract(text)`，不要把短码表内嵌进业务代码。
4. 肤色族用 `skin_tones()` / `with_skin_tone()`，不要手写 modifier 码点。
5. 用 `Group::count()` 与 `Version` 过滤替换手写统计。

## 5. 兼容性说明

- 0.2.0 → 0.3.0 仅新增 API；`search`/`get_by_name` 结果与旧实现逐项一致（有白盒对比测试）。
- 0.1.0 → 0.2.0 无破坏性变更；0.x 阶段按 SemVer 声明。
- `Emoji` 字段始终私有；只通过 getter 读取，避免依赖内部索引语义。

## 6. 参考

- [API 参考](api_reference.md) · [架构](architecture.md) · [已知边界](known-gaps.md)