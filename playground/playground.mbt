///|
/// 浏览器演示导出层：全部 String/Int32 输入输出，无复杂 ABI。

///|
fn shortcode_text(e : @emoji.Emoji) -> String {
  match e.shortcode() {
    Some(code) => code
    None => "-"
  }
}

///|
fn version_text(e : @emoji.Emoji) -> String {
  let v = e.unicode_version()
  v.major.to_string() + "." + v.minor.to_string()
}

///|
/// 单行：glyph \t shortcode \t name \t unicode 版本。
fn row(e : @emoji.Emoji) -> String {
  e.to_string() +
  "\t" +
  shortcode_text(e) +
  "\t" +
  e.name() +
  "\t" +
  version_text(e)
}

///|
fn lookup(q : String) -> @emoji.Emoji? {
  match @emoji.get(q) {
    Some(e) => Some(e)
    None =>
      match @emoji.get_by_name(q) {
        Some(e) => Some(e)
        None => @emoji.get_by_shortcode(q)
      }
  }
}

///|
#export_name("emoji_version")
pub fn emoji_version() -> String {
  "0.3.1"
}

///|
#export_name("emoji_count")
pub fn emoji_count() -> Int32 {
  @emoji.count()
}

///|
/// 按 CLDR 名称子串搜索（最多 24 条），每行四列（glyph/短码/名称/版本）。
#export_name("emoji_search")
pub fn emoji_search(term : String) -> String {
  if term.length() == 0 {
    return ""
  }
  let hits = @emoji.search(term)
  let lines : Array[String] = []
  let limit = if hits.length() < 24 { hits.length() } else { 24 }
  for i in 0..<limit {
    lines.push(row(hits[i]))
  }
  lines.join("\n")
}

///|
/// 精确查询：支持 glyph / CLDR name / GitHub shortcode。
#export_name("emoji_inspect")
pub fn emoji_inspect(q : String) -> String {
  match lookup(q) {
    Some(e) => row(e)
    None => ""
  }
}

///|
/// 名称查询：glyph / name / shortcode → CLDR 名称。
#export_name("emoji_name")
pub fn emoji_name(q : String) -> String {
  match lookup(q) {
    Some(e) => e.name()
    None => ""
  }
}

///|
/// 分组查询：`Group \t 默认子集数量`。
#export_name("emoji_group")
pub fn emoji_group(q : String) -> String {
  match lookup(q) {
    Some(e) => {
      let group = e.group()
      group.to_string() + "\t" + group.count().to_string()
    }
    None => ""
  }
}

///|
/// 9 个分组计数，每行 `Group \t count`。
#export_name("emoji_stats")
pub fn emoji_stats() -> String {
  let lines : Array[String] = []
  for group in @emoji.Group::iter() {
    lines.push(group.to_string() + "\t" + group.count().to_string())
  }
  lines.join("\n")
}

///|
/// 肤色变体：每行一个 glyph；不支持肤色时返回原 emoji 一行。
#export_name("emoji_skin")
pub fn emoji_skin(q : String) -> String {
  match lookup(q) {
    Some(e) =>
      match e.skin_tones() {
        Some(tones) => {
          let lines : Array[String] = []
          for variant in tones {
            lines.push(variant.to_string())
          }
          lines.join("\n")
        }
        None => e.to_string()
      }
    None => ""
  }
}

///|
/// 从文本中提取全部 emoji（四列一行）。
#export_name("emoji_extract")
pub fn emoji_extract(text : String) -> String {
  let found = @emoji.extract(text)
  let lines : Array[String] = []
  for e in found {
    lines.push(row(e))
  }
  lines.join("\n")
}

///|
/// 随机 N 个默认肤色 emoji（1..40），每行四列。
#export_name("emoji_random")
pub fn emoji_random(n : Int32) -> String {
  let count = if n < 1 { 1 } else if n > 40 { 40 } else { n }
  let lines : Array[String] = []
  for _ in 0..<count {
    match @emoji.random() {
      Some(e) => lines.push(row(e))
      None => ()
    }
  }
  lines.join("\n")
}
