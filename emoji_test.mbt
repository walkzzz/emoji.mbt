// Blackbox tests run against the package's public API. Use `@emoji` to import.
// Prefer high-level behaviors over implementation details.
// Run `moon test` to execute and `moon test --update` to refresh snapshots.

///|
test "get: 完整元数据（上游 🤌 示例）" {
  let hand = @emoji.get("🤌").unwrap()
  assert_eq(hand.glyph, "🤌")
  assert_eq(hand.name, "pinched fingers")
  assert_eq(hand.emoji_version, @emoji.Version::new(13, 0))
  assert_eq(hand.unicode_version(), @emoji.Version::new(13, 0))
  assert_eq(hand.group, @emoji.PeopleAndBody)
  assert_true(hand.skin_tone() is Some(@emoji.Default))
  assert_eq(hand.shortcode(), Some("pinched_fingers"))
}

///|
test "get: 无肤色家族时 skin_tone 为 None（上游 😎 示例）" {
  let cool = @emoji.get("😎").unwrap()
  assert_true(cool.skin_tone() is None)
  assert_true(cool.skin_tones() is None)
  assert_true(cool.with_skin_tone(@emoji.Medium) is None)
}

///|
test "get: 未限定输入返回完全限定版本（上游 🐿 示例）" {
  let chipmunk = @emoji.get("🐿").unwrap()
  assert_eq(chipmunk.glyph, "🐿️")
  assert_eq(chipmunk.shortcode(), Some("chipmunk"))
}

///|
test "get: 查询不存在返回 None" {
  assert_true(@emoji.get("not an emoji") is None)
  assert_true(@emoji.get("") is None)
}

///|
test "skin_tones: 全家族迭代（上游 🙌🏼 示例）" {
  let raised_hands = @emoji.get("🙌🏼").unwrap()
  let tones = raised_hands.skin_tones().unwrap().collect()
  assert_eq(tones.map(fn(e) { e.glyph }), [
    "🙌", "🙌🏻", "🙌🏼", "🙌🏽", "🙌🏾", "🙌🏿",
  ])
}

///|
test "with_skin_tone: 跨变体选择（上游 🙌🏼→MediumDark 示例）" {
  let raised_hands = @emoji.get("🙌🏼").unwrap()
  let target = raised_hands.with_skin_tone(@emoji.MediumDark).unwrap()
  assert_eq(target.glyph, "🙌🏾")
}

///|
test "skin_tones: 26 肤色组合（上游 couple 示例）" {
  let couple = @emoji.get("👩‍❤️‍👨").unwrap()
  assert_eq(couple.skin_tones().unwrap().count(), 26)
  let styled = couple.with_skin_tone(@emoji.DarkAndMediumLight).unwrap()
  assert_eq(styled.glyph, "👩🏿‍❤️‍👨🏼")
}

///|
test "get_by_shortcode: 短码查询（上游 rocket 示例）" {
  let rocket = @emoji.get_by_shortcode("rocket").unwrap()
  assert_eq(rocket.glyph, "🚀")
  assert_eq(rocket.name, "rocket")
  assert_true(@emoji.get_by_shortcode("no_such_shortcode") is None)
}

///|
test "iter: CLDR 顺序头部与肤色过滤（上游示例）" {
  let faces = @emoji.iter().take(5).collect()
  assert_eq(faces.map(fn(e) { e.glyph }), [
    "😀", "😃", "😄", "😁", "😆",
  ])
  // 非默认肤色不出现在 iter 中
  let waving = @emoji.iter().filter(fn(e) { e.glyph == "👋" }).collect()
  assert_eq(waving.length(), 1)
  assert_eq(waving[0].glyph, "👋")
}

///|
test "iter: 全量计数与 iter 计数一致" {
  assert_eq(@emoji.count(), @emoji.iter().count())
  assert_true(@emoji.count() > 1800)
}

///|
test "Group: emojis 迭代（上游 FoodAndDrink 与 Flags 示例）" {
  let fruit = @emoji.FoodAndDrink.emojis().take(5).collect()
  assert_eq(fruit.map(fn(e) { e.glyph }), [
    "🍇", "🍈", "🍉", "🍊", "🍋",
  ])
  let flags = @emoji.Flags.emojis().take(5).collect()
  assert_eq(flags.map(fn(e) { e.glyph }), [
    "🏁", "🚩", "🎌", "🏴", "🏳️",
  ])
}

///|
test "Group::iter: 顺序与数量（上游示例）" {
  let groups = @emoji.Group::iter().collect()
  assert_eq(groups.length(), 9)
  assert_eq(groups[0], @emoji.SmileysAndEmotion)
  assert_eq(groups[1], @emoji.PeopleAndBody)
  assert_eq(groups[8], @emoji.Flags)
}

///|
test "unicode_version: Emoji 11 前版本派生（上游 🍎 示例）" {
  let apple = @emoji.get("🍎").unwrap()
  assert_eq(apple.emoji_version, @emoji.Version::new(0, 6))
  assert_eq(apple.unicode_version(), @emoji.Version::new(6, 0))
  let villain = @emoji.get("🦹").unwrap()
  assert_eq(villain.emoji_version, @emoji.Version::new(11, 0))
  assert_eq(villain.unicode_version(), @emoji.Version::new(11, 0))
}

///|
test "shortcodes: 多短码 emoji（上游 😆 示例）" {
  let laughing = @emoji.get("😆").unwrap()
  assert_eq(laughing.shortcodes, ["laughing", "satisfied"])
  assert_eq(laughing.shortcode(), Some("laughing"))
}

///|
test "to_string: 返回 emoji 本体" {
  let rocket = @emoji.get("🚀").unwrap()
  assert_eq(rocket.to_string(), "🚀")
}

///|
test "get_by_name: 精确名称查询（增值 API）" {
  let rocket = @emoji.get_by_name("rocket").unwrap()
  assert_eq(rocket.glyph, "🚀")
  assert_true(@emoji.get_by_name("no such name") is None)
}

///|
test "search: 大小写不敏感子串搜索（增值 API）" {
  let results = @emoji.search("GRINNING FACE")
  assert_true(results.length() > 0)
  assert_eq(results[0].glyph, "😀")
  // 仅默认肤色子集：肤色变体名不出现
  assert_eq(@emoji.search("waving hand: light skin tone").length(), 0)
}

///|
test "random_with: chacha8 种子可复现（增值 API）" {
  let seed = b"\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f\x10\x11\x12\x13\x14\x15\x16\x17\x18\x19\x1a\x1b\x1c\x1d\x1e\x1f\x20"
  let r1 : @random.Rand = @random.Rand::chacha8(seed~)
  let a = @emoji.random_with(r1).unwrap()
  let r2 : @random.Rand = @random.Rand::chacha8(seed~)
  let b = @emoji.random_with(r2).unwrap()
  assert_eq(a.glyph, b.glyph)
}

///|
test "iter_version_ge: 版本过滤（增值 API）" {
  let all = @emoji.iter_version_ge(@emoji.Version::new(0, 0))
  assert_eq(all.count(), @emoji.count())
  let recent = @emoji.iter_version_ge(@emoji.Version::new(18, 0)).collect()
  assert_true(recent.length() > 0)
  let mut i = 0
  while i < recent.length() {
    assert_true(recent[i].unicode_version() >= @emoji.Version::new(18, 0))
    i += 1
  }
}

///|
test "utf8_bytes: UTF-8 字节编码（上游 🚀 as_bytes 示例）" {
  let rocket = @emoji.get("🚀").unwrap()
  assert_eq(rocket.utf8_bytes(), b"\xf0\x9f\x9a\x80")
}
