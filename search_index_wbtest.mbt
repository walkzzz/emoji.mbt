// 0.3.0 预计算/哈希白盒测试；0.3.2 起 get_by_name 走归一化回退（大小写/下划线）。

///|
fn linear_search(term : String) -> Array[Emoji] {
  let t = term.to_lower()
  let out : Array[Emoji] = []
  for i in 0..<@data.default_idxs.length() {
    let idx = @data.default_idxs[i]
    if @data.emojis_names[idx].to_lower().contains(t) {
      out.push(emoji_at(idx))
    }
  }
  out
}

///|
fn glyphs(items : Array[Emoji]) -> Array[String] {
  items.map(fn(e) { e.to_string() })
}

///|
test "search: 预计算路径与线性结果一致" {
  for
    term in [
      "cat", "face", "smile", "flag", "rocket", "a", "heart", "grinning", "zz",
    ] {
    assert_eq(glyphs(search(term)), glyphs(linear_search(term)))
  }
}

///|
test "search: 预计算小写名称与数据表对齐" {
  let names = lower_names()
  assert_eq(names.length(), @data.emojis_names.length())
  for idx in @data.default_idxs {
    assert_eq(names[idx], @data.emojis_names[idx].to_lower())
  }
}

///|
test "get_by_name: 哈希与线性结果一致，大写形态归一到同一记录（0.3.2）" {
  let names = @data.emojis_names
  for idx in @data.default_idxs {
    let name = names[idx]
    match get_by_name(name) {
      Some(e) => assert_eq(e.glyph, @data.emojis_glyphs[idx])
      None => fail("hash miss: " + name)
    }
    if name.length() > 0 {
      let upper = name.to_upper()
      if upper != name {
        // 大写形态只能走归一化哈希：必须命中，且归一化名称一致
        match get_by_name(upper) {
          Some(e) => assert_eq(normalize_name(e.name()), normalize_name(name))
          None => fail("normalized miss: " + upper)
        }
      }
    }
  }
}

///|
test "normalize_name: 小写 + 下划线/连字符归一为空格（0.3.2）" {
  assert_eq(normalize_name("Grinning_Face"), "grinning face")
  assert_eq(normalize_name("grinning-face"), "grinning face")
  assert_eq(normalize_name("A_B-C d"), "a b c d")
  assert_eq(normalize_name(""), "")
}

///|
/// 不变量：默认子集内原始名称与归一化名称都唯一。
/// 这是两个哈希索引「不去重」的前提；数据升级后此测试失败即说明必须恢复去重分支。
test "不变量: 默认子集名称与归一化名称均唯一" {
  let raw : Map[String, Unit] = Map([])
  let norm : Map[String, Unit] = Map([])
  for idx in @data.default_idxs {
    let name = @data.emojis_names[idx]
    assert_true(!raw.contains(name))
    raw[name] = ()
    let n = normalize_name(name)
    assert_true(!norm.contains(n))
    norm[n] = ()
  }
  assert_eq(raw.length(), @data.default_idxs.length())
  assert_eq(norm.length(), @data.default_idxs.length())
}

///|
test "get_by_name: 未登记名称返回 None" {
  assert_true(get_by_name("zz-no-such-name") is None)
  assert_true(get_by_name("") is None)
}

///|
test "search: 未命中 token 返回空" {
  assert_eq(search("-not-a-token-").length(), 0)
  assert_eq(
    glyphs(search("-not-a-token-")),
    glyphs(linear_search("-not-a-token-")),
  )
}
