# walkzzz/emoji.mbt

![MoonBit](https://img.shields.io/badge/MoonBit-0.3.2-blue)
![tests](https://img.shields.io/badge/tests-125%20%C3%974%20targets-brightgreen)
![coverage](https://img.shields.io/badge/coverage-96%25%20(library)%20%2F%2098%25%20(core)-brightgreen)
![mutation](https://img.shields.io/badge/mutation-17%2F17%20KILLED-brightgreen)
![prove](https://img.shields.io/badge/prove-5%20goals%20proved-blueviolet)
![targets](https://img.shields.io/badge/targets-native%20%7C%20js%20%7C%20wasm%20%7C%20wasm--gc-informational)
![license](https://img.shields.io/badge/license-Apache--2.0-green)

✨ Pure MoonBit emoji library: lookup emoji, access metadata and GitHub shortcodes, iterate over all emoji in Unicode CLDR order. Zero FFI, multi-target (native / wasm-gc / js / wasm).

API ported from Rust [`emojis`](https://github.com/rossmacarthur/emojis) 0.9.1, built on the Unicode 18.0 emoji data.

## Features

- O(log n) lookup by glyph (accepts unqualified / minimally qualified input), gemoji shortcode, or exact CLDR name
- Rich metadata: name, group, emoji version, Unicode version, skin tone, shortcodes
- CLDR-ordered iteration over all emojis (default skin tone only), per-group iteration; `iter()` is lazy
- Skin tone families: iterate all variants (up to 26 combinations) or select a specific tone
- MoonBit value-add APIs (`@since 0.1.0 moonbit`): `count`, `get_by_name`, `search`, `random` / `random_with`, `iter_version_ge`, `Group::to_string`, `SkinTone::to_string`
- 0.3.0: `Emoji::name` / `group` / `shortcodes` / `emoji_version` getters, `Version::to_string`, `Group::count`, `extract(text)`, precomputed name index
- Built-in CLI: `ls` / `search` / `find` / `show` / `count`
- Runnable example: `moon run examples/tour`

## Engineering quality (verified)

| Dimension | Measured evidence |
|-----------|-------------------|
| Tests | **125/125** on native; the same suite is green on js / wasm / wasm-gc |
| Test layers | black-box + white-box + quickcheck properties (fixed seeds) + CLI rendering + executable README doctests |
| Coverage | core **98%** (265/268), library incl. CLI **96%** (330/342); hard gate core >=95%, library >=90% |
| Mutation | **50/50 KILLED** (100%, `scripts/mutation_test.mbtx`) |
| Formal verification | **5 goals proved** (`moon prove` + Z3 4.8.12; every proven function is really called) |
| CI | check (4 targets deny-warn) / contract (.mbti drift) / prove / native 3-OS matrix / portable 3 targets / coverage / manual mutation |
| Benchmarks (native release) | glyph 340 ns · name hash 190 ns · search("face") 130 µs · extract 69 µs · group count 94 ns · 26-tone family 6.95 µs |

Details: [docs/TEST_REPORT.md](docs/TEST_REPORT.md) · [docs/GATE_REPORT.md](docs/GATE_REPORT.md) · [docs/known-gaps.md](docs/known-gaps.md)

## Getting started

Add the dependency and import the module root package:

```bash
moon add walkzzz/emoji.mbt
```

Lookup by glyph — the returned `Emoji` carries full metadata:

```mbt check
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

```mbt check
///|
test "unqualified" {
  let chipmunk = @emoji.get("🐿").unwrap()
  assert_eq(chipmunk.glyph, "🐿️")
  assert_eq(chipmunk.shortcode(), Some("chipmunk"))
}
```

Skin tone families are laid out consecutively; iterate them or select one:

```mbt check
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

```mbt check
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

```mbt check
///|
test "value add" {
  assert_eq(@emoji.get_by_name("rocket").unwrap().glyph, "🚀")
  assert_eq(@emoji.search("GRINNING FACE")[0].glyph, "😀")
  let seed = b"\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f\x10\x11\x12\x13\x14\x15\x16\x17\x18\x19\x1a\x1b\x1c\x1d\x1e\x1f\x20"
  let r = @random.Rand::chacha8(seed~)
  let any = @emoji.random_with(r).unwrap()
  assert_eq(
    any.glyph,
    @emoji.random_with(@random.Rand::chacha8(seed~)).unwrap().glyph,
  )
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
| `get_by_name(name)` | — | CLDR name lookup (exact hit is O(1); case / `_` / `-` tolerant fallback since 0.3.2) |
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

## FAQ

**Why does `get("🐿")` return `"🐿️"` (with VS16)?**
The table stores fully-qualified sequences; unqualified / minimally-qualified input is normalized at generation time, so lookup always returns the fully-qualified emoji.

**Why is `count()` 1923 while `emojis_glyphs` has 3963 records?**
3963 includes every skin-tone variant record; `count()` / `iter()` expose the default-tone subset (1923) in CLDR order.

**Which targets are supported?**
native, js, wasm and wasm-gc share one pure-MoonBit implementation — no FFI, no per-target conditional compilation.

**Why is `search` relatively slow (~214 µs)?**
It is an O(n) case-insensitive substring scan over 1923 names. A name inverted index is a 0.3.0 candidate; see [docs/known-gaps.md](docs/known-gaps.md) GAP-4.

**How do I add emoji or upgrade Unicode?**
Swap the vendored tarball (`.vendor/emojis-<ver>.crate`), run `node scripts/extract_upstream.mjs --emit-manifest` to unpack it into `data/upstream/`, point `data/gen.mbtx` at the new paths, regenerate with `moon run data/gen.mbtx` + `moon fmt`, then run the full gate suite (`moon test`, coverage gate, mutation matrix). Never hand-edit `data/*.mbt`.

## Data provenance & licensing

- API design ported from [emojis](https://github.com/rossmacarthur/emojis) 0.9.1 (MIT OR Apache-2.0)
- Emoji data derived from Unicode 18.0 emoji data (Unicode License v3) and [gemoji](https://github.com/github/gemoji) v4.1.0 (MIT), via the upstream generated tables
- Regenerate: `node scripts/extract_upstream.mjs && moon run data/gen.mbtx && moon fmt`. The upstream crates.io tarball is vendored (`.vendor/emojis-0.9.1.crate`, 128 KB, sha256 pinned in the script + `.vendor/manifest.json`), so the generated tables are byte-reproducible — CI job `data-repro` re-runs the whole path and fails on any drift.

## License

Apache-2.0
