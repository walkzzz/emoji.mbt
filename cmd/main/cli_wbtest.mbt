// CLI 白盒测试：渲染纯函数（cmd/main 包内）。
// White-box tests for the pure rendering helpers in cmd/main.

///|
test "cli: 无参数输出用法" {
  let out = render([])
  assert_true(out.contains("usage: moon run cmd/main"))
  assert_true(out.contains("  count           count emojis"))
}

///|
test "cli: 未知命令回落到用法" {
  assert_true(render(["nope"]).contains("usage: moon run cmd/main"))
}

///|
test "cli: count 总数与分组统计" {
  let out = render_count()
  assert_true(out.contains("total: 1923\n"))
  assert_true(out.contains("SmileysAndEmotion: 172\n"))
  assert_true(out.contains("PeopleAndBody: 390\n"))
  assert_true(out.contains("Flags: 270\n"))
}

///|
test "cli: ls 单分组" {
  let out = render_ls(["ls", "Flags"])
  assert_true(out.contains("🏁 chequered flag\n") || out.contains("🏁 "))
  assert_true(!out.contains("😀 grinning face"))
}

///|
test "cli: ls 未知分组" {
  assert_true(
    render_ls(["ls", "NoSuchGroup"]).contains("unknown group: NoSuchGroup"),
  )
}

///|
test "cli: ls 无参数输出全部（首行 CLDR 顺序）" {
  let out = render_ls(["ls"])
  assert_true(out.has_prefix("😀 grinning face\n"))
  assert_true(out.contains("🚩 triangular flag\n"))
}

///|
test "cli: search 缺少参数提示" {
  assert_true(render_search(["search"]).contains("usage: search <term>"))
}

///|
test "cli: search 大小写不敏感" {
  let out = render_search(["search", "GRINNING FACE"])
  assert_true(out.has_prefix("😀 grinning face\n"))
}

///|
test "cli: find 三种查询通道（glyph/shortcode/name）" {
  assert_true(render_find(["find", "🚀"]).contains("name: rocket\n"))
  assert_true(render_find(["find", "rocket"]).contains("glyph: 🚀\n"))
  assert_true(render_find(["find", "rocket"]).contains("shortcode: rocket\n"))
}

///|
test "cli: find 未命中与缺参数" {
  assert_true(
    render_find(["find", "no_such_thing"]).contains("not found: no_such_thing"),
  )
  assert_true(render_find(["find"]).contains("usage: find <query>"))
}

///|
test "cli: find 对大小写/下划线宽容（0.3.2，与 search 语义对齐）" {
  let expected = render_find(["find", "grinning face"])
  assert_true(expected.contains("glyph: 😀\n"))
  assert_eq(render_find(["find", "Grinning Face"]), expected)
  assert_eq(render_find(["find", "grinning_face"]), expected)
  assert_eq(render_find(["find", "GRINNING-FACE"]), expected)
  // 短码大小写
  assert_true(render_find(["find", "Rocket"]).contains("glyph: 🚀\n"))
}

///|
test "cli: show 未限定输入归一 + 无肤色分支" {
  let chip = render_show(["show", "🐿"])
  assert_true(chip.contains("glyph: 🐿️\n"))
  assert_true(chip.contains("skin_tone: n/a\n"))
  let rocket = render_show(["show", "🚀"])
  assert_true(rocket.contains("shortcode: rocket\n"))
  assert_true(render_show(["show", "nope"]).contains("not found: nope"))
  assert_true(render_show(["show"]).contains("usage: show <glyph>"))
}

///|
test "cli: render 分发" {
  assert_true(render(["count"]).contains("total: "))
  assert_true(render(["show", "🚀"]).contains("glyph: 🚀"))
  assert_true(render(["ls", "Flags"]).contains("🏁"))
  assert_true(render(["search", "grin"]).has_prefix("😀 grinning face\n"))
  assert_true(render(["find", "rocket"]).contains("glyph: 🚀\n"))
}

///|
test "cli: show 肤色分支与无短码分支" {
  assert_true(
    render_show(["show", "👋🏼"]).contains("skin_tone: MediumLight"),
  )
  assert_true(render_show(["show", "🫫"]).contains("shortcode: n/a"))
}
