// 全量 oracle（0.3.1）：把「抽样属性测试」升级为「全表穷举」。
// 设计依据：《测试系统理论》L3 覆盖必要不充分 —— 覆盖率高≠断言有效；
// 这里对每个索引键 / 每条记录 / 每个肤色族逐一断言，作为变异测试之外的独立召回面。
// Exhaustive oracles: every index key, every record, every skin-tone family is
// asserted individually (not sampled), so that surviving mutants cannot hide
// behind a 300-sample generator.

///|
fn oracle_tone(i : Int32) -> SkinTone {
  tone_from_idx(i).unwrap()
}

///|
/// 判断 a 是否为 b 的子序列（逐字符有序包含）。
/// glyph_index 里的「最小限定/未限定」键是目标序列的子序列（缺 VS16 / keycap 成分）。
fn oracle_is_subsequence(a : Array[Char], b : Array[Char]) -> Bool {
  let mut i = 0
  let mut j = 0
  while i < a.length() && j < b.length() {
    if a[i] == b[j] {
      i += 1
    }
    j += 1
  }
  i == a.length()
}

///|
/// 去掉限定符（VS16 U+FE0F、keycap U+20E3）：把「限定/未限定」两种写法归一。
fn oracle_skeleton(s : String) -> String {
  String::from_array(
    s.to_array().filter(fn(c) { c.to_int() != 0xFE0F && c.to_int() != 0x20E3 }),
  )
}

///|
test "oracle: glyph_index 全部 5399 键经 get 命中且落表一致" {
  let pairs = @data.glyph_index
  let mut bad = ""
  let mut i = 0
  while i < pairs.length() {
    let (key, expected) = pairs[i]
    match get(key) {
      Some(e) =>
        if e.glyph != @data.emojis_glyphs[expected] && bad == "" {
          bad = "key=" +
            key +
            " expected=" +
            @data.emojis_glyphs[expected] +
            " got=" +
            e.glyph
        }
      None => if bad == "" { bad = "miss key=" + key }
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: glyph_index 键与目标同骨架（或为目标的截断键）" {
  // 上游 get() 语义：最小限定/未限定输入 → 返回完全限定版本。因此键与目标必须：
  // ① 去 VS16/keycap 后逐字相等（限定差异）；或 ② 键是目标的子序列（上游截断键如 "#️"）。
  // 该断言在 0.3.1 抓到上游 24 条「同肤色双人 ❤ 序列」键错配（已由 data/gen.mbtx 修正）。
  let pairs = @data.glyph_index
  let mut exact = 0
  let mut truncated = 0
  let mut bad = ""
  let mut i = 0
  while i < pairs.length() {
    let (key, expected) = pairs[i]
    let target = @data.emojis_glyphs[expected]
    if oracle_skeleton(key) == oracle_skeleton(target) {
      exact += 1
    } else if oracle_is_subsequence(key.to_array(), target.to_array()) {
      truncated += 1
    } else if bad == "" {
      bad = "key=" + key + " target=" + target
    }
    i += 1
  }
  assert_eq(bad, "")
  assert_eq(exact + truncated, pairs.length())
  assert_true(truncated <= 12)
}

///|
test "oracle: shortcode_index 全部 1913 键命中且记录含该短码" {
  let pairs = @data.shortcode_index
  let mut bad = ""
  let mut i = 0
  while i < pairs.length() {
    let (key, expected) = pairs[i]
    match get_by_shortcode(key) {
      Some(e) =>
        if e.glyph != @data.emojis_glyphs[expected] && bad == "" {
          bad = "key=" +
            key +
            " expected=" +
            @data.emojis_glyphs[expected] +
            " got=" +
            e.glyph
        }
      None => if bad == "" { bad = "miss shortcode=" + key }
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 全部 3963 条记录 extract(glyph) 单条还原" {
  let mut bad = ""
  let mut i = 0
  while i < @data.emojis_glyphs.length() {
    let g = @data.emojis_glyphs[i]
    let got = extract(g)
    if got.length() != 1 || got[0].glyph != g {
      if bad == "" {
        bad = "i=" +
          i.to_string() +
          " glyph=" +
          g +
          " size=" +
          got.length().to_string()
      }
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 全部记录在噪声文本中单条还原（不吞邻字符）" {
  let mut bad = ""
  let mut i = 0
  while i < @data.emojis_glyphs.length() {
    let g = @data.emojis_glyphs[i]
    let got = extract("a" + g + "b")
    if got.length() != 1 || got[0].glyph != g {
      if bad == "" {
        bad = "i=" +
          i.to_string() +
          " glyph=" +
          g +
          " size=" +
          got.length().to_string()
      }
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 全部相邻记录对不跨边界合并" {
  let n = @data.emojis_glyphs.length()
  let mut bad = ""
  let mut i = 0
  while i + 1 < n {
    let a = @data.emojis_glyphs[i]
    let b = @data.emojis_glyphs[i + 1]
    let got = extract(a + "x" + b)
    if got.length() != 2 || got[0].glyph != a || got[1].glyph != b {
      if bad == "" {
        bad = "i=" +
          i.to_string() +
          " a=" +
          a +
          " b=" +
          b +
          " size=" +
          got.length().to_string()
      }
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 最长 glyph 长度不超过提取窗口" {
  let mut max_len = 0
  for g in @data.emojis_glyphs {
    let l = g.to_array().length()
    if l > max_len {
      max_len = l
    }
  }
  assert_true(max_len <= MAX_GLYPH_CHARS)
}

///|
test "oracle: 332 个肤色族 × 26 序号 with_skin_tone 全映射" {
  let n = @data.emojis_glyphs.length()
  let mut bad = ""
  let mut k = 0
  while k < n {
    let base = @data.emojis_base_idxs[k]
    let vn = @data.emojis_variant_ns[k]
    if base == k {
      let head = emoji_at(k)
      let mut ti = 0
      while ti < 26 {
        let tone = oracle_tone(ti)
        let got = head.with_skin_tone(tone)
        if ti < vn {
          match got {
            Some(e) => {
              if e.glyph != @data.emojis_glyphs[base + ti] && bad == "" {
                bad = "base=" +
                  base.to_string() +
                  " ti=" +
                  ti.to_string() +
                  " got=" +
                  e.glyph
              }
              if e.tone_idx != ti && bad == "" {
                bad = "base=" +
                  base.to_string() +
                  " ti=" +
                  ti.to_string() +
                  " tone_idx=" +
                  e.tone_idx.to_string()
              }
            }
            None =>
              if bad == "" {
                bad = "unexpected None base=" +
                  base.to_string() +
                  " ti=" +
                  ti.to_string()
              }
          }
        } else {
          match got {
            Some(e) =>
              if bad == "" {
                bad = "unexpected Some base=" +
                  base.to_string() +
                  " ti=" +
                  ti.to_string() +
                  " glyph=" +
                  e.glyph
              }
            None => ()
          }
        }
        ti += 1
      }
    }
    k += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 每个族成员的 skin_tones 覆盖全族且首项为默认版" {
  let n = @data.emojis_glyphs.length()
  let mut bad = ""
  let mut k = 0
  while k < n {
    let base = @data.emojis_base_idxs[k]
    let vn = @data.emojis_variant_ns[k]
    if base >= 0 {
      let members = emoji_at(k).skin_tones().unwrap().collect()
      if members.length() != vn {
        if bad == "" {
          bad = "k=" +
            k.to_string() +
            " size=" +
            members.length().to_string() +
            " vn=" +
            vn.to_string()
        }
      } else {
        if members[0].glyph != @data.emojis_glyphs[base] && bad == "" {
          bad = "k=" + k.to_string() + " head=" + members[0].glyph
        }
        let mut j = 0
        while j < vn {
          if members[j].glyph != @data.emojis_glyphs[base + j] && bad == "" {
            bad = "k=" +
              k.to_string() +
              " j=" +
              j.to_string() +
              " got=" +
              members[j].glyph
          }
          j += 1
        }
      }
    }
    k += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 1923 个默认名称 get_by_name 全命中且取 CLDR 首个同名" {
  let first_glyph : Map[String, String] = Map([])
  let mut bad = ""
  let mut i = 0
  while i < @data.default_idxs.length() {
    let idx = @data.default_idxs[i]
    let name = @data.emojis_names[idx]
    let expected = @data.emojis_glyphs[idx]
    match get_by_name(name) {
      Some(e) =>
        if e.glyph != expected && bad == "" {
          bad = "name=" + name + " expected=" + expected + " got=" + e.glyph
        }
      None => if bad == "" { bad = "miss name=" + name }
    }
    match first_glyph.get(name) {
      Some(g) =>
        if g != expected && bad == "" {
          bad = "duplicate name=" + name + " first=" + g + " later=" + expected
        }
      None => first_glyph[name] = expected
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 抽样名称 search 与参考过滤等价（大小写不敏感）" {
  let total = @data.default_idxs.length()
  let mut bad = ""
  let mut i = 0
  while i < total {
    if i.mod(6) == 0 {
      let idx = @data.default_idxs[i]
      let term = @data.emojis_names[idx]
      let lower = term.to_lower()
      let hits = search(term)
      let hits_upper = search(term.to_upper())
      if hits.length() != hits_upper.length() && bad == "" {
        bad = "case mismatch term=" + term
      }
      let mut found = false
      for e in hits {
        if e.glyph == @data.emojis_glyphs[idx] {
          found = true
        }
        if !e.name.to_lower().contains(lower) && bad == "" {
          bad = "extra hit term=" + term + " name=" + e.name
        }
      }
      if !found && bad == "" {
        bad = "missing self term=" + term
      }
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: search(\"\") 返回全量默认子集且顺序与 iter 一致" {
  let all = search("")
  let seq = iter().collect()
  assert_eq(all.length(), seq.length())
  let mut bad = ""
  let mut i = 0
  while i < all.length() {
    if all[i].glyph != seq[i].glyph && bad == "" {
      bad = "i=" +
        i.to_string() +
        " search=" +
        all[i].glyph +
        " iter=" +
        seq[i].glyph
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: 9 个分组计数之和等于总数且逐组一致" {
  let seq = iter().collect()
  let mut sum = 0
  let mut bad = ""
  for g in Group::iter() {
    let c = g.count()
    sum += c
    let manual = seq.filter(fn(e) { e.group() == g }).length()
    if manual != c && bad == "" {
      bad = "group=" +
        g.to_string() +
        " cached=" +
        c.to_string() +
        " manual=" +
        manual.to_string()
    }
  }
  assert_eq(bad, "")
  assert_eq(sum, count())
}

///|
test "oracle: iter_version_ge 与参考谓词在 12 个阈值上等价" {
  let thresholds = [
    Version::new(0, 0),
    Version::new(0, 6),
    Version::new(1, 0),
    Version::new(5, 0),
    Version::new(11, 0),
    Version::new(12, 0),
    Version::new(13, 0),
    Version::new(13, 1),
    Version::new(14, 0),
    Version::new(15, 0),
    Version::new(16, 0),
    Version::new(18, 0),
  ]
  let seq = iter().collect()
  let mut bad = ""
  for v in thresholds {
    let got = iter_version_ge(v)
    let manual = seq.filter(fn(e) {
      @verify.version_ge(
        e.unicode_version().major,
        e.unicode_version().minor,
        v.major,
        v.minor,
      )
    })
    let got_n = got.count()
    if got_n != manual.length() && bad == "" {
      bad = "v=" +
        v.to_string() +
        " got=" +
        got_n.to_string() +
        " manual=" +
        manual.length().to_string()
    }
  }
  assert_eq(bad, "")
}

///|
test "oracle: 全部记录 unicode_version 单调不低于 emoji_version" {
  let mut bad = ""
  for e in iter() {
    let uv = e.unicode_version()
    let ev = e.emoji_version()
    let ok = uv.major > ev.major ||
      (uv.major == ev.major && uv.minor >= ev.minor) ||
      (ev.major == 13 && ev.minor == 1)
    if !ok && bad == "" {
      bad = "glyph=" +
        e.glyph +
        " emoji=" +
        ev.to_string() +
        " unicode=" +
        uv.to_string()
    }
    if uv.major > 18 && bad == "" {
      bad = "unicode future glyph=" + e.glyph + " uv=" + uv.to_string()
    }
  }
  assert_eq(bad, "")
}

///|
test "oracle: 全部记录 shortcode() 等于短码数组首项" {
  let mut bad = ""
  let mut i = 0
  while i < @data.emojis_glyphs.length() {
    let e = emoji_at(i)
    let scs = e.shortcodes()
    match e.shortcode() {
      Some(s) =>
        if scs.length() == 0 || scs[0] != s {
          if bad == "" {
            bad = "i=" + i.to_string() + " glyph=" + e.glyph
          }
        }
      None =>
        if scs.length() != 0 && bad == "" {
          bad = "empty shortcode but non-empty array i=" + i.to_string()
        }
    }
    i += 1
  }
  assert_eq(bad, "")
}

///|
test "oracle: default_idxs 恰好等于默认子集谓词全集" {
  let in_default : Map[Int32, Bool] = Map([])
  for k in @data.default_idxs {
    in_default[k] = true
  }
  let mut expected = 0
  let mut bad = ""
  let mut k = 0
  while k < @data.emojis_glyphs.length() {
    let ok = @verify.in_default_subset(
      @data.emojis_base_idxs[k],
      @data.emojis_tone_idxs[k],
    )
    if ok {
      expected += 1
      if !in_default.contains(k) && bad == "" {
        bad = "missing default k=" + k.to_string()
      }
    }
    k += 1
  }
  assert_eq(bad, "")
  assert_eq(expected, @data.default_idxs.length())
}

///|
test "oracle: Version 全序与 (major, minor) 字元序一致" {
  let versions = [
    Version::new(0, 6),
    Version::new(0, 7),
    Version::new(1, 0),
    Version::new(5, 0),
    Version::new(13, 0),
    Version::new(13, 1),
    Version::new(18, 0),
  ]
  let mut bad = ""
  for a in versions {
    for b in versions {
      let lexicographic = a.major < b.major ||
        (a.major == b.major && a.minor < b.minor)
      if (a < b) != lexicographic && bad == "" {
        bad = "cmp " + a.to_string() + " vs " + b.to_string()
      }
    }
  }
  assert_eq(bad, "")
}

///|
test "oracle: random() 200 次抽样均落在默认子集" {
  let allowed : Map[String, Bool] = Map([])
  for e in iter() {
    allowed[e.glyph] = true
  }
  let mut bad = ""
  let mut i = 0
  while i < 200 {
    match random() {
      Some(e) =>
        if !allowed.contains(e.glyph) && bad == "" {
          bad = "glyph=" + e.glyph
        }
      None => if bad == "" { bad = "None" }
    }
    i += 1
  }
  assert_eq(bad, "")
}
