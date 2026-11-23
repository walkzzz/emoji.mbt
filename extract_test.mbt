// 0.3.0 文本提取黑盒测试：最长匹配、肤色、ZWJ、旗帜与混合文本。

///|
test "extract: 文本中的 emoji 顺序" {
  let found = @emoji.extract("I ❤️ 🚀")
  assert_eq(found.length(), 2)
  assert_eq(found[0].to_string(), "❤️")
  assert_eq(found[1].to_string(), "🚀")
}

///|
test "extract: 肤色变体按具体 glyph 返回" {
  let found = @emoji.extract("👍🏽")
  assert_eq(found.length(), 1)
  assert_eq(found[0].to_string(), "👍🏽")
}

///|
test "extract: 连续 emoji 与混合文本" {
  assert_eq(@emoji.extract("😀😀").length(), 2)
  assert_eq(@emoji.extract("hello 🚀 world 😀!").length(), 2)
  assert_eq(@emoji.extract("no emoji here").length(), 0)
  assert_eq(@emoji.extract("").length(), 0)
}

///|
test "extract: 家庭 ZWJ 与旗帜" {
  assert_eq(@emoji.extract("👨‍👩‍👧").length(), 1)
  assert_eq(@emoji.extract("🇨🇳").length(), 1)
}

///|
test "extract: 提取结果可回查元数据" {
  let found = @emoji.extract("🚀")
  assert_eq(found.length(), 1)
  assert_eq(found[0].name(), "rocket")
  assert_eq(found[0].group(), @emoji.TravelAndPlaces)
}
