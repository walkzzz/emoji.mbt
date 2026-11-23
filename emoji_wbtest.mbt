// Whitebox tests run within the package scope.
// Use them to validate internal helpers or invariants.
// Keep them focused; public behavior belongs in `_test.mbt`.

///|
/// 线性查找 glyph_index 键，返回 EMOJIS 下标
fn wb_find_glyph(key : String) -> Int32? {
  let pairs = @data.glyph_index
  let mut i = 0
  let mut found : Int32? = None
  while i < pairs.length() {
    if pairs[i].0 == key {
      found = Some(pairs[i].1)
      break
    }
    i += 1
  }
  found
}

///|
/// 线性查找 shortcode_index 键
fn wb_find_shortcode(key : String) -> Int32? {
  let pairs = @data.shortcode_index
  let mut i = 0
  let mut found : Int32? = None
  while i < pairs.length() {
    if pairs[i].0 == key {
      found = Some(pairs[i].1)
      break
    }
    i += 1
  }
  found
}

///|
test "data: 规模与上游 0.9.1 生成输出一致" {
  assert_eq(@data.emojis_glyphs.length(), 3963)
  assert_eq(@data.emojis_names.length(), 3963)
  assert_eq(@data.emojis_emoji_versions.length(), 3963)
  assert_eq(@data.emojis_groups.length(), 3963)
  assert_eq(@data.emojis_base_idxs.length(), 3963)
  assert_eq(@data.emojis_variant_ns.length(), 3963)
  assert_eq(@data.emojis_tone_idxs.length(), 3963)
  assert_eq(@data.emojis_shortcodes.length(), 3963)
  assert_eq(@data.glyph_index.length(), 5399)
  assert_eq(@data.shortcode_index.length(), 1913)
}

///|
test "data: unicode 版本常量与 CLDR 顺序头部" {
  assert_eq(@data.unicode_version_major, 18)
  assert_eq(@data.unicode_version_minor, 0)
  // 上游 iter() 文档示例：CLDR 顺序前 5 个
  assert_eq(
    [
      @data.emojis_glyphs[0],
      @data.emojis_glyphs[1],
      @data.emojis_glyphs[2],
      @data.emojis_glyphs[3],
      @data.emojis_glyphs[4],
    ],
    ["😀", "😃", "😄", "😁", "😆"],
  )
}

///|
test "data: glyph_index 严格递增排序（二分前提）" {
  let pairs = @data.glyph_index
  let mut i = 1
  while i < pairs.length() {
    assert_true(pairs[i - 1].0 < pairs[i].0)
    i += 1
  }
}

///|
test "data: shortcode_index 严格递增排序" {
  let pairs = @data.shortcode_index
  let mut i = 1
  while i < pairs.length() {
    assert_true(pairs[i - 1].0 < pairs[i].0)
    i += 1
  }
}

///|
test "data: 肤色家族结构（waving hand 六变体连续排列）" {
  // 上游文档示例：🙌/👋 等基础版 skin_tone=Some((base, n, Default))
  let base = wb_find_glyph("👋")
  assert_true(base is Some(_))
  let i = base.unwrap()
  assert_eq(@data.emojis_variant_ns[i], 6)
  assert_eq(@data.emojis_tone_idxs[i], 0)
  assert_eq(@data.emojis_base_idxs[i], i)
  // 变体按 SkinTone 枚举序连续排列：Light → Dark
  assert_eq(@data.emojis_glyphs[i + 1], "👋🏻")
  assert_eq(@data.emojis_glyphs[i + 2], "👋🏼")
  assert_eq(@data.emojis_glyphs[i + 5], "👋🏿")
  let mut t = 0
  while t < 6 {
    assert_eq(@data.emojis_tone_idxs[i + t], t)
    t += 1
  }
}

///|
test "data: 26 肤色组合家族存在（双人对序列）" {
  // 上游文档示例：couple with heart 有 26 个肤色组合
  let mut found26 = false
  let mut i = 0
  while i < @data.emojis_variant_ns.length() {
    if @data.emojis_variant_ns[i] == 26 {
      found26 = true
      break
    }
    i += 1
  }
  assert_true(found26)
}

///|
test "data: 短码查询与 Emojis 联动一致" {
  // 上游文档示例：🤔 → "thinking"；🚀 → "rocket"
  let thinking = wb_find_shortcode("thinking")
  assert_true(thinking is Some(_))
  let ti = thinking.unwrap()
  assert_eq(@data.emojis_glyphs[ti], "🤔")
  let mut has_thinking = false
  let scs = @data.emojis_shortcodes[ti]
  let mut j = 0
  while j < scs.length() {
    if scs[j] == "thinking" {
      has_thinking = true
    }
    j += 1
  }
  assert_true(has_thinking)
  let rocket = wb_find_shortcode("rocket")
  assert_true(rocket is Some(_))
  assert_eq(@data.emojis_glyphs[rocket.unwrap()], "🚀")
}

///|
test "data: glyph 索引含完全限定与未限定变体键" {
  // 上游 get() 文档示例：unqualified "🐿" → fully qualified "🐿️"
  let fq = wb_find_glyph("🐿️")
  assert_true(fq is Some(_))
  let uq = wb_find_glyph("🐿")
  assert_true(uq is Some(_))
  assert_eq(fq.unwrap(), uq.unwrap())
  assert_eq(@data.emojis_glyphs[fq.unwrap()], "🐿️")
}

///|
test "data: emoji_version 到 unicode_version 映射" {
  // 上游 gen/mod.rs 映射表：(0,6)→(6,0)、(1,0)→(8,0)、(5,0)→(10,0)、(13,1)→(13,0)
  let m = @data.emoji_version_to_unicode_version
  assert_true(m.contains((0, 6, 6, 0)))
  assert_true(m.contains((0, 7, 7, 0)))
  assert_true(m.contains((1, 0, 8, 0)))
  assert_true(m.contains((2, 0, 8, 0)))
  assert_true(m.contains((3, 0, 9, 0)))
  assert_true(m.contains((4, 0, 9, 0)))
  assert_true(m.contains((5, 0, 10, 0)))
  assert_true(m.contains((13, 1, 13, 0)))
}

///|
test "data: 全量基址与变体数不变量" {
  // 每条记录：base_idx=-1（无肤色族）或 0<=tone_idx<variant_n 且 base_idx+variant_n<=N
  let n = @data.emojis_glyphs.length()
  let mut i = 0
  while i < n {
    let bi = @data.emojis_base_idxs[i]
    let vn = @data.emojis_variant_ns[i]
    if bi >= 0 {
      assert_true(bi + vn <= n)
      assert_true(@data.emojis_tone_idxs[i] >= 0)
      assert_true(@data.emojis_tone_idxs[i] < vn)
    }
    i += 1
  }
}

///|
test "data: 索引值域不变量" {
  let n = @data.emojis_glyphs.length()
  let mut i = 0
  while i < @data.glyph_index.length() {
    let idx = @data.glyph_index[i].1
    assert_true(idx >= 0 && idx < n)
    i += 1
  }
  i = 0
  while i < @data.shortcode_index.length() {
    let idx = @data.shortcode_index[i].1
    assert_true(idx >= 0 && idx < n)
    i += 1
  }
}

///|
test "data: default_idxs 严格递增且等于默认子集" {
  let di = @data.default_idxs
  assert_eq(di.length(), count())
  let mut i = 1
  while i < di.length() {
    assert_true(di[i] > di[i - 1])
    i += 1
  }
  // 与 iter 过滤语义一致：全部为无肤色族或默认肤色
  let mut j = 0
  while j < di.length() {
    let idx = di[j]
    assert_true(
      @data.emojis_base_idxs[idx] < 0 || @data.emojis_tone_idxs[idx] == 0,
    )
    j += 1
  }
}

///|
test "private: tone_from_idx 越界返回 None" {
  assert_true(tone_from_idx(-1) is None)
  assert_true(tone_from_idx(-100) is None)
  assert_true(tone_from_idx(26) is None)
  assert_true(tone_from_idx(1000) is None)
}

///|
test "private: tone_from_idx 与 tone_to_idx 全 26 往返" {
  let mut i = 0
  while i < 26 {
    let tone = tone_from_idx(i).unwrap()
    assert_eq(tone_to_idx(tone), i)
    assert_eq(tone.to_string(), tone_from_idx(i).unwrap().to_string())
    i += 1
  }
}

///|
test "private: binary_search 命中/未命中/空表分支" {
  let pairs : Array[(String, Int32)] = [("a", 0), ("b", 1), ("c", 2)]
  assert_eq(binary_search(pairs, "a"), Some(0))
  assert_eq(binary_search(pairs, "b"), Some(1))
  assert_eq(binary_search(pairs, "c"), Some(2))
  assert_eq(binary_search(pairs, "aa"), None)
  assert_eq(binary_search(pairs, "d"), None)
  assert_eq(binary_search(pairs, "0"), None)
  let empty : Array[(String, Int32)] = []
  assert_eq(binary_search(empty, "a"), None)
}

///|
test "data: 默认子集谓词可执行不变量（verify 接入）" {
  let mut i = 0
  while i < @data.default_idxs.length() {
    let idx = @data.default_idxs[i]
    assert_true(
      @verify.in_default_subset(
        @data.emojis_base_idxs[idx],
        @data.emojis_tone_idxs[idx],
      ),
    )
    i += 1
  }
}

///|
test "data: 全量记录族结构基础不变量" {
  let n = @data.emojis_glyphs.length()
  let mut i = 0
  while i < n {
    let base = @data.emojis_base_idxs[i]
    let vn = @data.emojis_variant_ns[i]
    let tone = @data.emojis_tone_idxs[i]
    assert_true(vn >= 0)
    if base < 0 {
      assert_true(tone < 0)
      assert_true(vn == 0)
    } else {
      assert_true(vn >= 1)
      assert_true(tone >= 0 && tone < vn)
      assert_true(base + vn <= n)
    }
    i += 1
  }
}

///|
test "data: 短码索引键都在对应记录短码数组中" {
  let mut i = 0
  while i < @data.shortcode_index.length() {
    let (key, idx) = @data.shortcode_index[i]
    assert_true(@data.emojis_shortcodes[idx].contains(key))
    i += 1
  }
}

///|
test "data: emoji_at 全量字段非空" {
  let n = @data.emojis_glyphs.length()
  let mut i = 0
  while i < n {
    let e = emoji_at(i)
    assert_true(e.glyph.length() > 0)
    assert_true(e.name.length() > 0)
    assert_eq(e.glyph, @data.emojis_glyphs[i])
    i += 1
  }
}
