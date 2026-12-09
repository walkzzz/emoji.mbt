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
  // (0,6) 与 (0,7) major 相同：必须按 minor 区分映射，不能只匹配 major
  let neutral = @emoji.get("😐").unwrap()
  assert_eq(neutral.emoji_version, @emoji.Version::new(0, 7))
  assert_eq(neutral.unicode_version(), @emoji.Version::new(7, 0))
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

///|
test "Version: 字典序比较与字段" {
  let a = @emoji.Version::new(1, 2)
  let b = @emoji.Version::new(1, 3)
  let c = @emoji.Version::new(2, 0)
  assert_true(a < b)
  assert_true(a <= b)
  assert_true(b > a)
  assert_true(b >= a)
  assert_true(a < c)
  assert_true(a != b)
  assert_true(a == @emoji.Version::new(1, 2))
  assert_true(a.compare(a) == 0)
  assert_true(a.compare(b) < 0)
  assert_true(c.compare(a) > 0)
  assert_eq(a.major, 1)
  assert_eq(a.minor, 2)
}

///|
test "Group: to_string 与 iter 顺序/数量一致" {
  let expected = [
    "SmileysAndEmotion", "PeopleAndBody", "AnimalsAndNature", "FoodAndDrink", "TravelAndPlaces",
    "Activities", "Objects", "Symbols", "Flags",
  ]
  let groups = @emoji.Group::iter().collect()
  assert_eq(groups.length(), 9)
  let mut i = 0
  while i < 9 {
    assert_eq(groups[i].to_string(), expected[i])
    i += 1
  }
}

///|
test "SkinTone: to_string 全 26 变体" {
  let expected = [
    "Default", "Light", "MediumLight", "Medium", "MediumDark", "Dark", "LightAndMediumLight",
    "LightAndMedium", "LightAndMediumDark", "LightAndDark", "MediumLightAndLight",
    "MediumLightAndMedium", "MediumLightAndMediumDark", "MediumLightAndDark", "MediumAndLight",
    "MediumAndMediumLight", "MediumAndMediumDark", "MediumAndDark", "MediumDarkAndLight",
    "MediumDarkAndMediumLight", "MediumDarkAndMedium", "MediumDarkAndDark", "DarkAndLight",
    "DarkAndMediumLight", "DarkAndMedium", "DarkAndMediumDark",
  ]
  let tones = skin_tone_variants()
  assert_eq(tones.length(), 26)
  let mut i = 0
  while i < 26 {
    assert_eq(tones[i].to_string(), expected[i])
    i += 1
  }
}

///|
/// 按枚举声明顺序返回全部 26 个肤色。
fn skin_tone_variants() -> Array[@emoji.SkinTone] {
  [
    @emoji.Default,
    @emoji.Light,
    @emoji.MediumLight,
    @emoji.Medium,
    @emoji.MediumDark,
    @emoji.Dark,
    @emoji.LightAndMediumLight,
    @emoji.LightAndMedium,
    @emoji.LightAndMediumDark,
    @emoji.LightAndDark,
    @emoji.MediumLightAndLight,
    @emoji.MediumLightAndMedium,
    @emoji.MediumLightAndMediumDark,
    @emoji.MediumLightAndDark,
    @emoji.MediumAndLight,
    @emoji.MediumAndMediumLight,
    @emoji.MediumAndMediumDark,
    @emoji.MediumAndDark,
    @emoji.MediumDarkAndLight,
    @emoji.MediumDarkAndMediumLight,
    @emoji.MediumDarkAndMedium,
    @emoji.MediumDarkAndDark,
    @emoji.DarkAndLight,
    @emoji.DarkAndMediumLight,
    @emoji.DarkAndMedium,
    @emoji.DarkAndMediumDark,
  ]
}

///|
test "skin_tones: 26 族逐变体肤色与位置一一对应" {
  let couple = @emoji.get("👩‍❤️‍👨").unwrap()
  let all = couple.skin_tones().unwrap().collect()
  assert_eq(all.length(), 26)
  let tones = skin_tone_variants()
  let mut i = 0
  while i < 26 {
    assert_eq(all[i].skin_tone(), Some(tones[i]))
    assert_eq(all[i].with_skin_tone(tones[i]).unwrap().glyph, all[i].glyph)
    i += 1
  }
}

///|
test "with_skin_tone: 族内选择与越族边界" {
  let hand = @emoji.get("👋").unwrap()
  assert_eq(hand.skin_tones().unwrap().count(), 6)
  assert_eq(hand.with_skin_tone(@emoji.Default).unwrap().glyph, "👋")
  assert_eq(hand.with_skin_tone(@emoji.Dark).unwrap().glyph, "👋🏿")
  assert_true(hand.with_skin_tone(@emoji.LightAndMediumLight) is None)
}

///|
test "shortcode: 空短码数组返回 None" {
  // 🫫 在 gemoji 中无短码（短码表对应空数组）
  let face = @emoji.get("🫫").unwrap()
  assert_eq(face.shortcodes.length(), 0)
  assert_true(face.shortcode() is None)
  assert_true(face.skin_tone() is None)
}

///|
test "get_by_name: 大小写/分隔符宽容回退（0.3.2）" {
  let exact = @emoji.get_by_name("grinning face").unwrap()
  assert_eq(exact.glyph, "😀")
  // 大小写不敏感
  assert_eq(@emoji.get_by_name("Grinning Face").unwrap().glyph, exact.glyph)
  assert_eq(@emoji.get_by_name("GRINNING FACE").unwrap().glyph, exact.glyph)
  // gemoji / shortcode 风格分隔符等价于空格
  assert_eq(@emoji.get_by_name("grinning_face").unwrap().glyph, exact.glyph)
  assert_eq(@emoji.get_by_name("grinning-face").unwrap().glyph, exact.glyph)
  // 精确键仍走原语义
  assert_eq(@emoji.get_by_name("rocket").unwrap().glyph, "🚀")
  assert_eq(@emoji.get_by_name("Rocket").unwrap().glyph, "🚀")
  // 真实不存在 / 空串仍不命中
  assert_true(@emoji.get_by_name("zz-no-such-name") is None)
  assert_true(@emoji.get_by_name("") is None)
}

///|
test "get_by_shortcode: 大小写不敏感回退（0.3.2）" {
  let lower = @emoji.get_by_shortcode("rocket").unwrap()
  assert_eq(lower.glyph, "🚀")
  assert_eq(@emoji.get_by_shortcode("Rocket").unwrap().glyph, lower.glyph)
  assert_eq(@emoji.get_by_shortcode("ROCKET").unwrap().glyph, lower.glyph)
  // 未登记短码与空串仍不命中
  assert_true(@emoji.get_by_shortcode("no-such-code") is None)
  assert_true(@emoji.get_by_shortcode("") is None)
}

///|
test "search: 空串返回全量、无匹配返回空数组" {
  assert_eq(@emoji.search("").length(), @emoji.count())
  assert_eq(@emoji.search("zzzz-no-such-name").length(), 0)
}

///|
test "iter_version_ge: 版本边界与严格过滤" {
  let v13 = @emoji.Version::new(13, 0)
  let matches = @emoji.iter_version_ge(v13).collect()
  assert_true(matches.length() > 0)
  assert_true(matches.length() < @emoji.count())
  let mut i = 0
  while i < matches.length() {
    let uv = matches[i].unicode_version()
    assert_true(uv >= v13)
    i += 1
  }
}

///|
test "random_with: 结果落在默认肤色子集内" {
  let seed = b"\x10\x11\x12\x13\x14\x15\x16\x17\x18\x19\x1a\x1b\x1c\x1d\x1e\x1f\x20\x21\x22\x23\x24\x25\x26\x27\x28\x29\x2a\x2b\x2c\x2d\x2e\x2f"
  let r : @random.Rand = @random.Rand::chacha8(seed~)
  let mut i = 0
  while i < 32 {
    let e = @emoji.random_with(r).unwrap()
    let tone = e.skin_tone()
    assert_true(tone is None || tone is Some(@emoji.Default))
    assert_eq(@emoji.get(e.glyph).unwrap().glyph, e.glyph)
    i += 1
  }
}

///|
test "count: 上游 0.9.1 / Unicode 18.0 默认子集规模" {
  assert_eq(@emoji.count(), 1923)
}

///|
test "regression D-01: 同肤色双人 ❤ 未限定键不得映射到相邻肤色" {
  // 0.3.1 全量 oracle 发现：上游 emojis 0.9.1 unicode.rs 把「同肤色双人 ❤ 序列」的
  // 最小限定键指向了相邻肤色记录（👨🏼‍❤‍👨🏼 → 👨🏼‍❤️‍👨🏻）。已由 data/gen.mbtx 按骨架重映射修正。
  let pairs = [
    ("👨🏼‍❤‍👨🏼", "👨🏼‍❤️‍👨🏼"),
    ("👨🏽‍❤‍👨🏽", "👨🏽‍❤️‍👨🏽"),
    ("👨🏾‍❤‍👨🏾", "👨🏾‍❤️‍👨🏾"),
    ("👨🏿‍❤‍👨🏿", "👨🏿‍❤️‍👨🏿"),
    ("👩🏼‍❤‍👨🏼", "👩🏼‍❤️‍👨🏼"),
    ("👩🏼‍❤‍👩🏼", "👩🏼‍❤️‍👩🏼"),
    ("👩🏽‍❤‍👨🏽", "👩🏽‍❤️‍👨🏽"),
    ("👩🏽‍❤‍👩🏽", "👩🏽‍❤️‍👩🏽"),
    ("👩🏾‍❤‍👨🏾", "👩🏾‍❤️‍👨🏾"),
    ("👩🏾‍❤‍👩🏾", "👩🏾‍❤️‍👩🏾"),
    ("👩🏿‍❤‍👨🏿", "👩🏿‍❤️‍👨🏿"),
    ("👩🏿‍❤‍👩🏿", "👩🏿‍❤️‍👩🏿"),
  ]
  for pair in pairs {
    let (key, expected) = pair
    match @emoji.get(key) {
      Some(e) => assert_eq(e.glyph, expected)
      None => assert_true(false)
    }
  }
  // 上下限：MediumLight 族的默认版必须是两端同肤色
  let e = @emoji.get("👨🏼‍❤‍👨🏼").unwrap()
  assert_eq(e.skin_tone(), Some(@emoji.MediumLight))
  assert_eq(e.name(), "couple with heart: man, man, medium-light skin tone")
}

///|
test "random_with: 覆盖默认子集全范围（末位下标可达）" {
  // limit 少 1 的 off-by-one 不会让 6 万次抽样"看起来"异常，只有末位记录永不出现才暴露，
  // 故直接断言末位默认记录可被抽到，并要求重现覆盖 >= n-20。
  let seed = b"\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f\x10\x11\x12\x13\x14\x15\x16\x17\x18\x19\x1a\x1b\x1c\x1d\x1e\x1f\x20"
  let r : @random.Rand = @random.Rand::chacha8(seed~)
  let all = @emoji.iter().collect()
  let n = all.length()
  let last = all[n - 1].glyph
  let mut seen_last = false
  let distinct : Map[String, Unit] = Map([])
  let mut i = 0
  while i < 60000 {
    let e = @emoji.random_with(r).unwrap()
    if e.glyph == last {
      seen_last = true
    }
    if distinct.length() < n {
      distinct[e.glyph] = ()
    }
    i += 1
  }
  assert_true(seen_last)
  assert_true(distinct.length() >= n - 20)
}
