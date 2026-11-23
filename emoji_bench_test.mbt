// 基准测试（moon bench）：查询/迭代/搜索/肤色展开性能实测。
// Benchmarks (moon bench) for lookup, iteration, search and skin-tone expansion.

///|
test (b : @bench.T) {
  let hand = @emoji.get("👋").unwrap()
  let couple = @emoji.get("👩‍❤️‍👨").unwrap()

  // 预热惰性索引（避免首次构建计入基准）
  ignore(@emoji.search("face"))
  ignore(@emoji.get_by_name("rocket"))
  ignore(@emoji.extract("🚀"))
  ignore(@emoji.SmileysAndEmotion.count())

  b.bench(name="get_glyph_hit", fn() { b.keep(@emoji.get("🚀")) })
  b.bench(name="get_glyph_miss", fn() { b.keep(@emoji.get("zz-no-such-emoji")) })
  b.bench(name="get_by_shortcode", fn() {
    b.keep(@emoji.get_by_shortcode("rocket"))
  })
  b.bench(name="get_by_name_hash", fn() { b.keep(@emoji.get_by_name("rocket")) })
  b.bench(name="iter_take_100", fn() { b.keep(@emoji.iter().take(100).count()) })
  b.bench(name="count", fn() { b.keep(@emoji.count()) })
  b.bench(name="search_face", fn() { b.keep(@emoji.search("face").length()) })
  b.bench(name="extract_mixed", fn() {
    b.keep(@emoji.extract("hello 🚀 world 😀👍🏽").length())
  })
  b.bench(name="group_count", fn() { b.keep(@emoji.SmileysAndEmotion.count()) })
  b.bench(name="skin_family_6", fn() {
    b.keep(hand.skin_tones().unwrap().count())
  })
  b.bench(name="skin_family_26", fn() {
    b.keep(couple.skin_tones().unwrap().count())
  })
}
