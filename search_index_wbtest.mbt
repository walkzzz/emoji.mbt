// 0.3.0 预计算/哈希白盒测试：search 语义不变、get_by_name O(1) 且大小写敏感。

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
test "get_by_name: 哈希与线性结果一致且大小写敏感" {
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
        assert_true(get_by_name(upper) is None)
      }
    }
  }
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
