// 0.3.0 增值 API：元数据 getter、版本字符串与分组计数。
// 全部为只读视图，不改变数据结构与构造契约。

///|
/// CLDR 名称（上游 `name()`）。
///
/// The CLDR name of this emoji. (Upstream `name()`)
pub fn Emoji::name(self : Emoji) -> String {
  self.name
}

///|
/// 所属分组（上游 `group()`）。
///
/// The group this emoji belongs to. (Upstream `group()`)
pub fn Emoji::group(self : Emoji) -> Group {
  self.group
}

///|
/// 全部 gemoji 短码（可为空数组）；`shortcode()` 仍返回首个。
///
/// All gemoji shortcodes for this emoji (may be empty);
/// `shortcode()` still returns the first one.
pub fn Emoji::shortcodes(self : Emoji) -> Array[String] {
  self.shortcodes.copy()
}

///|
/// UTS #51 emoji 版本（上游 `emoji_version()`）。
///
/// The UTS #51 emoji version. (Upstream `emoji_version()`)
pub fn Emoji::emoji_version(self : Emoji) -> Version {
  self.emoji_version
}

///|
/// 版本字符串（如 `"16.0"`）。
///
/// Format this version as `major.minor`.
pub fn Version::to_string(self : Version) -> String {
  self.major.to_string() + "." + self.minor.to_string()
}

///|
/// 分组计数缓存（9 个；-1 表示未构建）。
let group_count_cache : Array[Int32] = [-1, -1, -1, -1, -1, -1, -1, -1, -1]

///|
fn group_index(group : Group) -> Int32 {
  match group {
    SmileysAndEmotion => 0
    PeopleAndBody => 1
    AnimalsAndNature => 2
    FoodAndDrink => 3
    TravelAndPlaces => 4
    Activities => 5
    Objects => 6
    Symbols => 7
    Flags => 8
  }
}

///|
fn ensure_group_counts() -> Unit {
  if group_count_cache[0] < 0 {
    let counts : Array[Int32] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
    for i in 0..<@data.default_idxs.length() {
      let idx = @data.default_idxs[i]
      let gi = @data.emojis_groups[idx]
      counts[gi] = counts[gi] + 1
    }
    for i in 0..<9 {
      group_count_cache[i] = counts[i]
    }
  }
}

///|
/// 该分组在默认肤色子集中的 emoji 数量（首次调用预计算，之后 O(1)）。
///
/// Number of default-skin-tone emojis in this group.
pub fn Group::count(self : Group) -> Int32 {
  ensure_group_counts()
  group_count_cache[group_index(self)]
}
