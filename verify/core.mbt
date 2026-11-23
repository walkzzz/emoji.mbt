// 形式化验证（moon proof / Why3 + SMT）。
//
// 证明义务由 SMT 机器可查；"已证明 = 已使用"：本包函数均被主包真实调用
// （mid_point / tone_selectable / family_offset / version_ge）。
// 运行 `moon prove`（需 z3/cvc5/alt-ergo）；未装求解器时 `moon check` 仍通过
// （义务生成、验证延后）。
// Formal verification for emoji.mbt (moon proof / Why3 + SMT): proof
// obligations are machine-checkable, and every function here is really called
// by the root package ("proven = used"). Run `moon prove` with a solver
// installed; `moon check` still passes without one (obligations deferred).

///|
/// 二分查找中点：保证结果落在 [lo, hi] 内，且用 `lo + (hi - lo) / 2`
/// 避免 `lo + hi` 的 Int32 溢出。
///
/// Binary-search midpoint: the result stays inside [lo, hi]; the
/// `lo + (hi - lo) / 2` form avoids Int32 overflow of `lo + hi`.
/// Proof: lo >= 0, lo <= hi |- lo <= res <= hi.
/// Used by the root package binary search.
pub fn mid_point(
  lo : Int32,
  hi : Int32,
) -> Int32 where {
  proof_require: lo >= 0,
  proof_require: lo <= hi,
  proof_ensure: res => res >= lo && res <= hi,
} {
  lo + (hi - lo) / 2
}

///|
/// 肤色序号可选择性：数据表 `tone_idx` 只有 0..25 才是可选肤色，
/// -1 表示肤色不适用。
///
/// Selectability of a skin-tone index: only 0..25 are selectable tones;
/// -1 means "not applicable". Used by `tone_from_idx`.
pub fn tone_selectable(
  idx : Int32,
) -> Bool where {
  proof_ensure: res => res == (idx >= 0 && idx <= 25),
} {
  idx >= 0 && idx <= 25
}

///|
/// 肤色族内偏移：合法族下标 + 合法肤色偏移 = 族内位置，
/// 保证结果落在 [base, base + n) 区间内（不会越出肤色族）。
///
/// In-family offset: a valid base index plus a valid tone offset stays in
/// [base, base + n), never escaping the skin-tone family.
/// Used by `Emoji::with_skin_tone`.
pub fn family_offset(
  base : Int32,
  ti : Int32,
  n : Int32,
) -> Int32 where {
  proof_require: base >= 0,
  proof_require: ti >= 0,
  proof_require: ti < n,
  proof_ensure: res => res >= base && res < base + n,
} {
  base + ti
}

///|
/// 版本比较语义 >=：与 `Version` 的字典序（major 优先、minor 次之）
/// 逐字一致。
///
/// Version `>=` semantics: exactly the lexicographic order of `Version`
/// (major first, then minor). Used by `iter_version_ge`.
pub fn version_ge(
  major_a : Int32,
  minor_a : Int32,
  major_b : Int32,
  minor_b : Int32,
) -> Bool where {
  proof_ensure: res => {
    res == (major_a > major_b || (major_a == major_b && minor_a >= minor_b))
  },
} {
  major_a > major_b || (major_a == major_b && minor_a >= minor_b)
}

///|
/// 默认肤色子集谓词：一条记录属于 `iter()` 子集当且仅当
/// 「无肤色族」或「当前为默认肤色」。
///
/// Default-subset predicate: a record belongs to the `iter()` subset iff it
/// has no skin-tone family or is at the default tone. Used by data invariants
/// in white-box tests.
pub fn in_default_subset(
  base_idx : Int32,
  tone_idx : Int32,
) -> Bool where {
  proof_ensure: res => res == (base_idx < 0 || tone_idx == 0),
} {
  base_idx < 0 || tone_idx == 0
}
