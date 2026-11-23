///|
/// walkzzz/emoji.mbt CLI 入口：ls / search / find / show / count。
/// Entry point of the emoji CLI: ls / search / find / show / count.
/// Run with `moon run cmd/main <command> [args]`.
///
/// 渲染逻辑（`render_*`）与输出分离，便于白盒测试断言。
/// Rendering (`render_*`) is separated from printing so white-box tests can
/// assert on exact output.
fn main {
  let all = @env.args()
  // argv[0] 是可执行文件路径，实际参数从 args[1] 开始
  let args : Array[String] = []
  for i in 1..<all.length() {
    args.push(all[i])
  }
  let body = render(args).trim(chars="\n")
  if body.length() > 0 {
    println(body)
  }
}

///|
/// 根据 argv 渲染输出（纯函数，不写 stdout）。
///
/// Render output from argv (pure function, no stdout).
fn render(args : Array[String]) -> String {
  if args.length() == 0 {
    return usage_text()
  }
  match args[0] {
    "ls" => render_ls(args)
    "search" => render_search(args)
    "find" => render_find(args)
    "show" => render_show(args)
    "count" => render_count()
    _ => usage_text()
  }
}

///|
fn usage_text() -> String {
  "walkzzz/emoji.mbt CLI\n" +
  "usage: moon run cmd/main <command> [args]\n" +
  "  ls [group]      list emojis (optionally of one group)\n" +
  "  search <term>   search by name substring (case-insensitive)\n" +
  "  find <query>    lookup by glyph / shortcode / name\n" +
  "  show <glyph>    show emoji metadata\n" +
  "  count           count emojis in total and per group\n"
}

///|
fn render_ls(args : Array[String]) -> String {
  let sb = StringBuilder()
  if args.length() >= 2 {
    let name = args[1]
    let mut found = false
    for g in @emoji.Group::iter() {
      if g.to_string() == name {
        found = true
        for e in g.emojis() {
          sb <+ "\{e.glyph} \{e.name}\n"
        }
      }
    }
    if !found {
      sb <+ "unknown group: \{name}\n"
    }
  } else {
    for e in @emoji.iter() {
      sb <+ "\{e.glyph} \{e.name}\n"
    }
  }
  sb.to_string()
}

///|
fn render_search(args : Array[String]) -> String {
  if args.length() < 2 {
    return "usage: search <term>\n"
  }
  let sb = StringBuilder()
  for e in @emoji.search(args[1]) {
    sb <+ "\{e.glyph} \{e.name}\n"
  }
  sb.to_string()
}

///|
fn render_find(args : Array[String]) -> String {
  if args.length() < 2 {
    return "usage: find <query>\n"
  }
  let q = args[1]
  let e = match @emoji.get(q) {
    Some(e) => Some(e)
    None =>
      match @emoji.get_by_shortcode(q) {
        Some(e) => Some(e)
        None => @emoji.get_by_name(q)
      }
  }
  match e {
    Some(e) => render_detail(e)
    None => "not found: \{q}\n"
  }
}

///|
fn render_show(args : Array[String]) -> String {
  if args.length() < 2 {
    return "usage: show <glyph>\n"
  }
  match @emoji.get(args[1]) {
    Some(e) => render_detail(e)
    None => "not found: \{args[1]}\n"
  }
}

///|
fn render_detail(e : @emoji.Emoji) -> String {
  let sb = StringBuilder()
  sb <+ "glyph: \{e.glyph}\n"
  sb <+ "name: \{e.name}\n"
  sb <+ "group: \{e.group.to_string()}\n"
  let ev = e.emoji_version
  sb <+ "emoji_version: \{ev.major}.\{ev.minor}\n"
  let uv = e.unicode_version()
  sb <+ "unicode_version: \{uv.major}.\{uv.minor}\n"
  match e.skin_tone() {
    Some(t) => sb <+ "skin_tone: \{t.to_string()}\n"
    None => sb <+ "skin_tone: n/a\n"
  }
  match e.shortcode() {
    Some(s) => sb <+ "shortcode: \{s}\n"
    None => sb <+ "shortcode: n/a\n"
  }
  sb.to_string()
}

///|
fn render_count() -> String {
  let sb = StringBuilder()
  sb <+ "total: \{@emoji.count()}\n"
  for g in @emoji.Group::iter() {
    sb <+ "\{g.to_string()}: \{g.emojis().count()}\n"
  }
  sb.to_string()
}
