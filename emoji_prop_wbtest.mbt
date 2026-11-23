// 属性测试（quickcheck，seed 固定可复现）：数据不变量与查询语义的可执行性质。
// Property tests (quickcheck, fixed seeds): executable properties over the
// data invariants and lookup semantics.

///|
test "property: 任意记录满足肤色族结构不变量" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let n = @data.emojis_glyphs.length()
      let idx = (i.mod(n) + n).mod(n)
      let base = @data.emojis_base_idxs[idx]
      let vn = @data.emojis_variant_ns[idx]
      let tone = @data.emojis_tone_idxs[idx]
      if vn < 0 {
        return false
      }
      if base < 0 {
        tone < 0 && vn == 0
      } else {
        vn >= 1 && tone >= 0 && tone < vn && base + vn <= n
      }
    },
    count=300,
    seed=2026,
  )
}

///|
test "property: 肤色序号枚举往返" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let n = (i.mod(26) + 26).mod(26)
      match tone_from_idx(n) {
        Some(tone) => tone_to_idx(tone) == n
        None => false
      }
    },
    count=300,
    seed=2027,
  )
}

///|
test "property: 任意族内肤色选择不越出原族" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let n = @data.emojis_glyphs.length()
      let idx = (i.mod(n) + n).mod(n)
      let base = @data.emojis_base_idxs[idx]
      let vn = @data.emojis_variant_ns[idx]
      if base < 0 {
        return true
      }
      let ti = (i.mod(vn) + vn).mod(vn)
      let tone = tone_from_idx(ti).unwrap()
      let picked = emoji_at(idx).with_skin_tone(tone).unwrap()
      picked.base_idx == base && picked.tone_idx == ti
    },
    count=300,
    seed=2028,
  )
}

///|
test "property: 任意 glyph_index 键均命中且返回表内记录" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let m = @data.glyph_index.length()
      let idx = (i.mod(m) + m).mod(m)
      let (key, expected) = @data.glyph_index[idx]
      match get(key) {
        Some(e) => e.glyph == @data.emojis_glyphs[expected]
        None => false
      }
    },
    count=300,
    seed=2029,
  )
}

///|
test "property: 未命中键返回 None" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let key = "zz-no-such-key-\{i.mod(1000)}"
      match get(key) {
        Some(_) => false
        None => true
      }
    },
    count=100,
    seed=2030,
  )
}

///|
test "property: iter 元素恒在默认子集且与 default_idxs 对齐" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let c = count()
      let idx = (i.mod(c) + c).mod(c)
      let e = iter().drop(idx).next().unwrap()
      e.glyph == @data.emojis_glyphs[@data.default_idxs[idx]] &&
      @verify.in_default_subset(e.base_idx, e.tone_idx)
    },
    count=200,
    seed=2031,
  )
}

///|
test "property: Version 比较反对称" {
  @quickcheck.check(
    fn(pair : (Int32, Int32)) -> Bool {
      let (a, b) = pair
      let ma = (a.mod(20) + 20).mod(20)
      let mb = (b.mod(20) + 20).mod(20)
      let mn_a = (a.mod(7) + 7).mod(7)
      let mn_b = (b.mod(7) + 7).mod(7)
      let va = Version::new(ma, mn_a)
      let vb = Version::new(mb, mn_b)
      let cmp = @verify.version_ge(ma, mn_a, mb, mn_b)
      let cmp_rev = @verify.version_ge(mb, mn_b, ma, mn_a)
      (va >= vb) == cmp && (vb >= va) == cmp_rev
    },
    count=200,
    seed=2032,
  )
}

///|
test "property: 倒排索引 search 结果均含查询词" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let terms = [
        "cat", "face", "smile", "flag", "rocket", "heart", "star", "food",
      ]
      let n = terms.length()
      let term = terms[(i.mod(n) + n).mod(n)]
      for e in search(term) {
        if !e.name.to_lower().contains(term) {
          return false
        }
      }
      true
    },
    count=100,
    seed=2033,
  )
}

///|
test "property: extract 拼接顺序与输入一致" {
  @quickcheck.check(
    fn(i : Int32) -> Bool {
      let c = count()
      let a = emoji_at(@data.default_idxs[(i.mod(c) + c).mod(c)])
      let b = emoji_at(@data.default_idxs[((i / 7).mod(c) + c).mod(c)])
      let found = extract(a.glyph + " " + b.glyph)
      found.length() == 2 &&
      found[0].glyph == a.glyph &&
      found[1].glyph == b.glyph
    },
    count=100,
    seed=2034,
  )
}
