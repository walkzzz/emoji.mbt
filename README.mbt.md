# walkzzz/emoji.mbt

✨ Pure MoonBit emoji library: lookup emoji, access metadata and GitHub shortcodes, iterate over all emoji in Unicode CLDR order. Zero FFI, multi-target (native / wasm-gc / js / wasm).

API ported from Rust [`emojis`](https://github.com/rossmacarthur/emojis) 0.9.1, built on the Unicode 18.0 emoji data.

## Features

- O(log n) lookup by glyph (accepts unqualified / minimally qualified input), gemoji shortcode, or exact CLDR name
- Rich metadata: name, group, emoji version, Unicode version, skin tone, shortcodes
- CLDR-ordered iteration over all emojis (default skin tone only), per-group iteration
- Skin tone families: iterate all variants (up to 26 combinations) or select a specific tone
- MoonBit value-add APIs (`@since 0.1.0 moonbit`): `count`, `get_by_name`, `search`, `random` / `random_with`, `iter_version_ge`, `Group::to_string`, `SkinTone::to_string`
- Built-in CLI: `ls` / `search` / `find` / `show` / `count`

## Getting started

Add the dependency and import the module root package:

```bash
moon add walkzzz/emoji.mbt
```

Lookup by glyph — the returned `Emoji` carries full metadata:

```moonbit nocheck
///|
test "lookup" {
  let rocket = @emoji.get("🚀").unwrap()
  assert_eq(rocket.glyph, "🚀")
  assert_eq(rocket.name, "rocket")
  assert_eq(rocket.group, @emoji.TravelAndPlaces)
  assert_eq(rocket.emoji_version, @emoji.Version::new(0, 6))
  assert_eq(rocket.shortcode(), Some("rocket"))
  assert_eq(rocket.utf8_bytes(), b"\xf0\x9f\x9a\x80")
}
```

Unqualified input resolves to the fully qualified version:

```moonbit nocheck
///|
test "unqualified" {
  let chipmunk = @emoji.get("🐿").unwrap()
  assert_eq(chipmunk.glyph, "🐿️")
  assert_eq(chipmunk.shortcode(), Some("chipmunk"))
}
```

Skin tone families are laid out consecutively; iterate them or select one:

```moonbit nocheck
///|
test "skin tones" {
  let raised_hands = @emoji.get("🙌🏼").unwrap()
  let tones = raised_hands.skin_tones().unwrap().collect()
  assert_eq(tones.map(fn(e) { e.glyph }), [
    "🙌", "🙌🏻", "🙌🏼", "🙌🏽", "🙌🏾", "🙌🏿",
  ])
  let target = raised_hands.with_skin_tone(@emoji.MediumDark).unwrap()
  assert_eq(target.glyph, "🙌🏾")
}
```

Iterate all emojis in CLDR order, or a single group:

```moonbit nocheck
///|
test "iteration" {
  let faces = @emoji.iter().take(5).collect()
  assert_eq(faces.map(fn(e) { e.glyph }), [
    "😀", "😃", "😄", "😁", "😆",
  ])
  let fruit = @emoji.FoodAndDrink.emojis().take(5).collect()
  assert_eq(fruit.map(fn(e) { e.glyph }), [
    "🍇", "🍈", "🍉", "🍊", "🍋",
  ])
}
```

MoonBit value-add APIs — search, name lookup, reproducible random, version filter:

```moonbit nocheck
///|
test "value add" {
  assert_eq(@emoji.get_by_name("rocket").unwrap().glyph, "🚀")
  assert_eq(@emoji.search("GRINNING FACE")[0].glyph, "😀")
  let seed = b"\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f\x10\x11\x12\x13\x14\x15\x16\x17\x18\x19\x1a\x1b\x1c\x1d\x1e\x1f\x20"
  let r = @random.Rand::chacha8(seed~)
  let any = @emoji.random_with(r).unwrap()
  assert_eq(any, @emoji.random_with(@random.Rand::chacha8(seed~)).unwrap())
  assert_eq(
    @emoji.iter_version_ge(@emoji.Version::new(18, 0)).count() > 0,
    true,
  )
}
```

## API overview

### Top-level functions

| MoonBit | Upstream | Description |
|---------|----------|-------------|
| `iter()` | `iter()` | All emojis, CLDR order, default skin tone only |
| `get(s)` | `get(s)` | O(log n) lookup by glyph, FE0F-tolerant |
| `get_by_shortcode(s)` | `get_by_shortcode(s)` | O(log n) lookup by gemoji shortcode |
| `count()` | — | Total emoji count (default subset) |
| `get_by_name(name)` | — | Exact CLDR name lookup |
| `search(term)` | — | Case-insensitive name substring search |
| `random()` / `random_with(r)` | — | Random emoji (chacha8-reproducible) |
| `iter_version_ge(v)` | — | Filter by Unicode version |

### `Emoji`

| Member | Upstream | Description |
|--------|----------|-------------|
| `glyph` | `as_str()` | The emoji string itself |
| `name` | `name()` | CLDR name |
| `emoji_version` | `emoji_version()` | UTS #51 version |
| `unicode_version()` | `unicode_version()` | Derived Unicode version |
| `group` | `group()` | CLDR group |
| `skin_tone()` | `skin_tone()` | Current skin tone |
| `skin_tones()` | `skin_tones()` | Iterate the whole family |
| `with_skin_tone(t)` | `with_skin_tone()` | Select a specific tone |
| `shortcode()` / `shortcodes` | `shortcode()` / `shortcodes()` | GitHub shortcodes |
| `utf8_bytes()` | `as_bytes()` | UTF-8 encoded bytes |
| `to_string()` | `Display` | The glyph |

`Group` (9 variants), `SkinTone` (26 variants) and `Version` mirror the upstream enums/structs with the same ordering and numbering.

## CLI

```bash
moon run cmd/main count          # totals per group
moon run cmd/main ls Flags       # list a group
moon run cmd/main find rocket    # glyph / shortcode / name lookup
moon run cmd/main show "🐿"      # full metadata (FE0F-tolerant)
moon run cmd/main search grin    # name substring search
```

## Data provenance & licensing

- API design ported from [emojis](https://github.com/rossmacarthur/emojis) 0.9.1 (MIT OR Apache-2.0)
- Emoji data derived from Unicode 18.0 emoji data (Unicode License v3) and [gemoji](https://github.com/github/gemoji) v4.1.0 (MIT), via the upstream generated tables
- Regenerate with `moon run data/gen.mbtx`

## License

Apache-2.0
