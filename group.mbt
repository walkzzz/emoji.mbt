// Group 分组枚举与迭代。

///|
/// emoji 分组（基于 Unicode CLDR 数据）。
///
/// A category for an emoji, based on Unicode CLDR data. (Upstream `Group`)
#derive(Compare, Eq, Debug)
pub(all) enum Group {
  SmileysAndEmotion
  PeopleAndBody
  AnimalsAndNature
  FoodAndDrink
  TravelAndPlaces
  Activities
  Objects
  Symbols
  Flags
}

///|
pub extend Group with Compare::{op_lt, op_le, op_ge, compare, op_gt}

///|
pub extend Group with Eq::{not_equal, equal}

///|
pub extend Group with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// 迭代全部分组（上游 `Group::iter()`）。
///
/// Returns an iterator over all groups. (Upstream `Group::iter()`)
pub fn Group::iter() -> Iter[Group] {
  [
    SmileysAndEmotion,
    PeopleAndBody,
    AnimalsAndNature,
    FoodAndDrink,
    TravelAndPlaces,
    Activities,
    Objects,
    Symbols,
    Flags,
  ].iter()
}

///|
/// 迭代该分组内全部 emoji（CLDR 顺序，仅默认肤色）。
///
/// Returns an iterator over all emojis in this group.
/// (Upstream `Group::emojis()`)
pub fn Group::emojis(self : Group) -> Iter[Emoji] {
  iter().filter(fn(e) { e.group == self })
}

///|
/// 分组序号转枚举（数据表 groups 列 → Group）。
fn group_from_idx(i : Int32) -> Group {
  match i {
    0 => SmileysAndEmotion
    1 => PeopleAndBody
    2 => AnimalsAndNature
    3 => FoodAndDrink
    4 => TravelAndPlaces
    5 => Activities
    6 => Objects
    7 => Symbols
    _ => Flags
  }
}

///|
/// 人类可读分组名（与上游 Debug 输出一致）。
///
/// Human-readable group name, matching upstream Debug output.
/// (MoonBit-specific, @since 0.1.0 moonbit)
pub fn Group::to_string(self : Group) -> String {
  match self {
    SmileysAndEmotion => "SmileysAndEmotion"
    PeopleAndBody => "PeopleAndBody"
    AnimalsAndNature => "AnimalsAndNature"
    FoodAndDrink => "FoodAndDrink"
    TravelAndPlaces => "TravelAndPlaces"
    Activities => "Activities"
    Objects => "Objects"
    Symbols => "Symbols"
    Flags => "Flags"
  }
}
