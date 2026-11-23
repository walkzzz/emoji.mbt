// walkzzz/emoji.mbt 功能巡览示例：查询 / 分组 / 搜索 / 肤色 / 版本过滤。
// Feature tour: lookup / groups / search / skin tones / version filter.
// 运行 / Run: moon run examples/tour

///|
fn main {
  // 1. 按字符查询（未限定输入自动归一）
  let chipmunk = @emoji.get("🐿").unwrap()
  println(
    "lookup: \{chipmunk.glyph} = \{chipmunk.name} (group=\{chipmunk.group.to_string()})",
  )

  // 2. 按 gemoji 短码与 CLDR 名称查询
  let rocket = @emoji.get_by_shortcode("rocket").unwrap()
  println("shortcode: \{rocket.shortcode().unwrap()} -> \{rocket.glyph}")

  // 3. 分组迭代（CLDR 顺序，仅默认肤色）
  let fruit = @emoji.FoodAndDrink.emojis().take(5).collect()
  println("food: \{fruit.map(fn(e) { e.glyph }).join("")}")

  // 4. 名称子串搜索（大小写不敏感）
  let grin = @emoji.search("GRINNING FACE")
  println("search: \{grin.length()} hit(s), first=\{grin[0].glyph}")

  // 5. 肤色家族展开与指定肤色
  let hand = @emoji.get("👋").unwrap()
  let family = hand.skin_tones().unwrap().collect()
  println(
    "skin family: \{family.length()} variants; MediumDark=\{hand.with_skin_tone(@emoji.MediumDark).unwrap().glyph}",
  )

  // 6. 版本过滤（Unicode 版本 >= 16.0）
  let recent = @emoji.iter_version_ge(@emoji.Version::new(16, 0)).count()
  println("unicode >= 16.0: \{recent} emoji (total \{@emoji.count()})")

  // 7. UTF-8 字节视图（四目标一致）
  println("utf8 bytes: \{rocket.utf8_bytes().length()}")
}
