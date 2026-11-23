// 0.3.0 名称倒排索引黑盒测试（search 语义保持）。

///|
test "search: rocket 唯一命中" {
  let hits = @emoji.search("rocket")
  assert_eq(hits.length(), 1)
  assert_eq(hits[0].to_string(), "🚀")
  assert_eq(hits[0].name(), "rocket")
}

///|
test "search: 大小写不敏感" {
  assert_eq(@emoji.search("CAT").length(), @emoji.search("cat").length())
  assert_eq(@emoji.search("Face").length(), @emoji.search("face").length())
}

///|
test "search: 空串返回全部，未命中返回空" {
  assert_eq(@emoji.search("").length(), @emoji.count())
  assert_eq(@emoji.search("zz-no-such-name").length(), 0)
}

///|
test "search: 多 token 子串匹配" {
  let hits = @emoji.search("smiling cat")
  assert_true(hits.length() > 0)
  for e in hits {
    assert_true(e.name().contains("smiling cat"))
  }
}

///|
test "search: 命中结果都包含查询词" {
  for term in ["face", "heart", "cat", "flag"] {
    let hits = @emoji.search(term)
    assert_true(hits.length() > 0)
    for e in hits {
      assert_true(e.name().contains(term))
    }
  }
}

///|
test "search: 前导空格与全空格不 trim（保持旧语义）" {
  assert_eq(@emoji.search("  cat").length(), 0)
  assert_eq(@emoji.search("   ").length(), 0)
}
