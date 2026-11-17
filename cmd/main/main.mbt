///|
/// walkzzz/emoji.mbt CLI 入口：ls / search / find / show / count。
/// Entry point of the emoji CLI: ls / search / find / show / count.
/// Run with `moon run cmd/main <command> [args]`.
fn main {
  let all = @env.args()
  // argv[0] 是可执行文件路径，实际参数从 args[1] 开始
  let args : Array[String] = []
  for i in 1..<all.length() {
    args.push(all[i])
  }
  if args.length() == 0 {
    print_usage()
  } else {
    match args[0] {
      "ls" => cmd_ls(args)
      "search" => cmd_search(args)
      "find" => cmd_find(args)
      "show" => cmd_show(args)
      "count" => cmd_count()
      _ => print_usage()
    }
  }
}

///|
fn print_usage() -> Unit {
  println("walkzzz/emoji.mbt CLI")
  println("usage: moon run cmd/main <command> [args]")
  println("  ls [group]      list emojis (optionally of one group)")
  println("  search <term>   search by name substring (case-insensitive)")
  println("  find <query>    lookup by glyph / shortcode / name")
  println("  show <glyph>    show emoji metadata")
  println("  count           count emojis in total and per group")
}

///|
fn cmd_ls(args : Array[String]) -> Unit {
  if args.length() >= 2 {
    let name = args[1]
    let mut found = false
    for g in @emoji.Group::iter() {
      if g.to_string() == name {
        found = true
        for e in g.emojis() {
          println("\{e.glyph} \{e.name}")
        }
      }
    }
    if !found {
      println("unknown group: \{name}")
    }
  } else {
    for e in @emoji.iter() {
      println("\{e.glyph} \{e.name}")
    }
  }
}

///|
fn cmd_search(args : Array[String]) -> Unit {
  if args.length() < 2 {
    println("usage: search <term>")
    return
  }
  for e in @emoji.search(args[1]) {
    println("\{e.glyph} \{e.name}")
  }
}

///|
fn cmd_find(args : Array[String]) -> Unit {
  if args.length() < 2 {
    println("usage: find <query>")
    return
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
    Some(e) => show_detail(e)
    None => println("not found: \{q}")
  }
}

///|
fn cmd_show(args : Array[String]) -> Unit {
  if args.length() < 2 {
    println("usage: show <glyph>")
    return
  }
  match @emoji.get(args[1]) {
    Some(e) => show_detail(e)
    None => println("not found: \{args[1]}")
  }
}

///|
fn show_detail(e : @emoji.Emoji) -> Unit {
  println("glyph: \{e.glyph}")
  println("name: \{e.name}")
  println("group: \{e.group.to_string()}")
  let ev = e.emoji_version
  println("emoji_version: \{ev.major}.\{ev.minor}")
  let uv = e.unicode_version()
  println("unicode_version: \{uv.major}.\{uv.minor}")
  match e.skin_tone() {
    Some(t) => println("skin_tone: \{t.to_string()}")
    None => println("skin_tone: n/a")
  }
  match e.shortcode() {
    Some(s) => println("shortcode: \{s}")
    None => println("shortcode: n/a")
  }
}

///|
fn cmd_count() -> Unit {
  println("total: \{@emoji.count()}")
  for g in @emoji.Group::iter() {
    println("\{g.to_string()}: \{g.emojis().count()}")
  }
}
