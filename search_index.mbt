// 名称预计算与精确查询哈希索引（0.3.0）。
// search 仍是线性扫描，但复用预计算的小写名称，避免每次调用分配 1923 次 to_lower；
// get_by_name 改为名称哈希，O(1) 精确匹配（大小写语义保持与旧实现一致）。
// 真正的子串倒排索引（trigram）列为 0.4.0 候选，需先验证 wasm 初始化预算。

///|
/// 惰性缓存：默认子集的小写名称（与 emojis_names 同下标）。
let lower_names_cache : Array[Array[String]?] = [None]

///|
fn lower_names() -> Array[String] {
  match lower_names_cache[0] {
    Some(names) => names
    None => {
      let names = @data.emojis_names.map(fn(name) { name.to_lower() })
      lower_names_cache[0] = Some(names)
      names
    }
  }
}

///|
/// 惰性缓存：原始 CLDR 名称 → 默认子集下标（重名保留首个，CLDR 顺序）。
let name_hash_cache : Array[Map[String, Int32]?] = [None]

///|
fn name_hash() -> Map[String, Int32] {
  match name_hash_cache[0] {
    Some(hash) => hash
    None => {
      let hash : Map[String, Int32] = Map([])
      for i in 0..<@data.default_idxs.length() {
        let idx = @data.default_idxs[i]
        // 默认子集名称唯一（白盒不变量测试保证），故无需去重分支
        hash[@data.emojis_names[idx]] = idx
      }
      name_hash_cache[0] = Some(hash)
      hash
    }
  }
}

///|
/// 名称归一化：小写 + `_` / `-` 视为空格，供 `get_by_name` 的宽容回退使用
/// （gemoji/shortcode 风格的 `grinning_face` 与 CLDR 的 `grinning face` 等价）。
fn normalize_name(name : String) -> String {
  name.to_lower().replace_all(old="_", new=" ").replace_all(old="-", new=" ")
}

///|
/// 惰性缓存：归一化名称 → 默认子集下标（碰撞保留 CLDR 顺序首个）。
/// 只在精确匹配失败时构建，精确路径零额外成本。
let name_norm_hash_cache : Array[Map[String, Int32]?] = [None]

///|
fn name_norm_hash() -> Map[String, Int32] {
  match name_norm_hash_cache[0] {
    Some(hash) => hash
    None => {
      let hash : Map[String, Int32] = Map([])
      for i in 0..<@data.default_idxs.length() {
        let idx = @data.default_idxs[i]
        // 归一化后仍唯一（同一不变量测试），无需去重分支
        hash[normalize_name(@data.emojis_names[idx])] = idx
      }
      name_norm_hash_cache[0] = Some(hash)
      hash
    }
  }
}

///|
/// 按 CLDR 名称大小写不敏感子串搜索（默认肤色子集，CLDR 顺序）。
/// 0.3.0 起复用预计算的小写名称，避免每次调用的 1923 次 lowercase 分配；
/// 语义与 0.2.0 完全一致（包括前导空格不 trim）。
///
/// Search emojis whose CLDR name contains the given term
/// (case-insensitive, default skin tone subset, CLDR order).
/// (MoonBit-specific, @since 0.1.0 moonbit; precomputed since 0.3.0)
pub fn search(term : String) -> Array[Emoji] {
  let t = term.to_lower()
  let names = lower_names()
  let result : Array[Emoji] = []
  if t.length() == 0 {
    for i in 0..<@data.default_idxs.length() {
      result.push(emoji_at(@data.default_idxs[i]))
    }
    return result
  }
  for i in 0..<@data.default_idxs.length() {
    let idx = @data.default_idxs[i]
    if names[idx].contains(t) {
      result.push(emoji_at(idx))
    }
  }
  result
}
