// MoonBit 增值 API（非上游 emojis 0.9.1 API 面，@since 0.1.0 moonbit）。
// 基于数据表 default_idxs（默认肤色子集，CLDR 顺序）。

///|
/// 按名称查询 emoji（默认肤色子集内的 CLDR 名称，如 "rocket"）；
/// 多个同名时返回 CLDR 顺序第一个。
///
/// 0.3.2 起对精确匹配失败做宽容回退：大小写不敏感，且 `_` / `-` 等价于空格
/// （`"Grinning Face"`、`"grinning_face"`、`"grinning-face"` 均命中 `grinning face`）。
/// 命中精确键时仍走哈希快路径，行为与 0.3.1 完全一致。
///
/// Lookup an emoji by CLDR name within the default skin tone subset.
/// Exact match first (hash fast path); on a miss it retries case-insensitively,
/// treating `_` and `-` as spaces. Returns the first match in CLDR order.
/// (MoonBit-specific, @since 0.1.0 moonbit; tolerant fallback since 0.3.2)
pub fn get_by_name(name : String) -> Emoji? {
  match name_hash().get(name) {
    Some(idx) => Some(emoji_at(idx))
    None =>
      match name_norm_hash().get(normalize_name(name)) {
        Some(idx) => Some(emoji_at(idx))
        None => None
      }
  }
}

///|
/// 随机取一个默认肤色 emoji（使用系统随机源，每次调用独立）。
///
/// Pick a random emoji from the default skin tone subset using a fresh
/// random source. (MoonBit-specific, @since 0.1.0 moonbit)
pub fn random() -> Emoji? {
  let r : @random.Rand = @random.Rand::Rand()
  random_with(r)
}

///|
/// 用给定随机源随机取一个 emoji（可复现：如 `@random.Rand::chacha8(seed)`）。
///
/// Pick a random emoji using the given random source; reproducible with
/// a seeded source such as chacha8.
/// (MoonBit-specific, @since 0.1.0 moonbit)
pub fn random_with(r : @random.Rand) -> Emoji? {
  let c = @data.default_idxs.length()
  if c == 0 {
    return None
  }
  Some(emoji_at(@data.default_idxs[r.int(limit=c)]))
}

///|
/// 迭代 Unicode 版本 >= v 的默认肤色 emoji（CLDR 顺序）。
///
/// Iterate emojis whose Unicode version is greater than or equal to v
/// (default skin tone subset, CLDR order). Mirrors the upstream
/// recommendation of filtering by `unicode_version()`.
/// (MoonBit-specific, @since 0.1.0 moonbit)
pub fn iter_version_ge(v : Version) -> Iter[Emoji] {
  iter().filter(fn(e) {
    let uv = e.unicode_version()
    @verify.version_ge(uv.major, uv.minor, v.major, v.minor)
  })
}
