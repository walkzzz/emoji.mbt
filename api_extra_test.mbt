// 0.3.0 元数据 getter 黑盒测试：name / group / shortcodes / emoji_version /
// Version::to_string / Group::count。

///|
test "api: name getter 与 get_by_name 往返" {
  let e = @emoji.get("🤌").unwrap()
  assert_eq(e.name(), "pinched fingers")
  assert_eq(@emoji.get_by_name(e.name()).unwrap().to_string(), "🤌")
}

///|
test "api: group getter" {
  assert_eq(@emoji.get("🚀").unwrap().group(), @emoji.TravelAndPlaces)
  assert_eq(@emoji.get("😀").unwrap().group(), @emoji.SmileysAndEmotion)
  assert_eq(@emoji.get("🍕").unwrap().group(), @emoji.FoodAndDrink)
}

///|
test "api: shortcodes 返回全部且为副本" {
  let smile = @emoji.get("😄").unwrap()
  assert_true(smile.shortcodes().contains("smile"))
  let before = smile.shortcodes().length()
  let copy = smile.shortcodes()
  copy.push("injected")
  assert_eq(smile.shortcodes().length(), before)
}

///|
test "api: emoji_version getter 与字符串" {
  let hand = @emoji.get("🤌").unwrap()
  assert_eq(hand.emoji_version(), @emoji.Version::new(13, 0))
  assert_eq(hand.emoji_version().to_string(), "13.0")
}

///|
test "api: Version::to_string" {
  assert_eq(@emoji.Version::new(16, 0).to_string(), "16.0")
  assert_eq(@emoji.Version::new(1, 1).to_string(), "1.1")
}

///|
test "api: Group::count 总和等于默认子集" {
  let mut total = 0
  for group in @emoji.Group::iter() {
    total += group.count()
  }
  assert_eq(total, @emoji.count())
  assert_eq(@emoji.FoodAndDrink.count(), 132)
}
