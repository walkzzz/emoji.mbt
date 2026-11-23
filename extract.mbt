// 文本提取（0.3.0）：从任意文本中按最长匹配提取 emoji。
// glyph → 全表下标索引惰性构建；支持肤色变体、ZWJ 序列与旗帜。

///|
/// glyph（含肤色/ZWJ 变体）→ 全表下标；重复 glyph 保留首个。
let glyph_index_cache : Array[Map[String, Int32]?] = [None]

///|
/// 单个 emoji 的最大字符长度（家庭 ZWJ 序列通常 ≤ 16）。
const MAX_GLYPH_CHARS : Int32 = 16

///|
fn build_glyph_index() -> Map[String, Int32] {
  let index : Map[String, Int32] = Map([])
  for i in 0..<@data.emojis_glyphs.length() {
    let glyph = @data.emojis_glyphs[i]
    if !index.contains(glyph) {
      index[glyph] = i
    }
  }
  index
}

///|
fn glyph_index() -> Map[String, Int32] {
  match glyph_index_cache[0] {
    Some(index) => index
    None => {
      let index = build_glyph_index()
      glyph_index_cache[0] = Some(index)
      index
    }
  }
}

///|
/// 从文本中提取全部 emoji，按出现顺序返回（最长匹配优先）。
/// 非 emoji 文本被跳过；肤色变体与 ZWJ 序列按具体 glyph 返回。
///
/// Extract every emoji from `text` in order, preferring the longest match.
/// Non-emoji text is skipped; skin-tone and ZWJ sequences are returned as
/// their concrete glyph.
pub fn extract(text : String) -> Array[Emoji] {
  let index = glyph_index()
  let chars = text.to_array()
  let out : Array[Emoji] = []
  let n = chars.length()
  let mut i = 0
  while i < n {
    let remaining = n - i
    let mut len = if remaining < MAX_GLYPH_CHARS {
      remaining
    } else {
      MAX_GLYPH_CHARS
    }
    let mut hit = false
    while len >= 1 && !hit {
      let candidate = String::from_array(chars[i:i + len])
      match index.get(candidate) {
        Some(idx) => {
          out.push(emoji_at(idx))
          i += len
          hit = true
        }
        None => len -= 1
      }
    }
    if !hit {
      i += 1
    }
  }
  out
}
