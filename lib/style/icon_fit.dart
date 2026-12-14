/// How a `customIcon` (an [IconData] glyph) fills the square it is drawn
/// into, `size × size` points.
enum CNIconFit {
  /// The glyph's visible ink fills the square (the default).
  ///
  /// Every glyph comes out as large as the square allows, whatever room its
  /// font gives it: Material's `add` fills an 18 pt square as fully as
  /// `settings`, so narrow glyphs look larger and bolder than wide ones.
  ink,

  /// The glyph's em box fills the square, as Flutter's `Icon` draws it.
  ///
  /// Each glyph keeps the room its font designer gave it, so a row of icons
  /// from one font keeps its proportions, as SF Symbols do: at 18 pt,
  /// Material's `add` is about 10.5 pt wide and `settings` about 14 pt. A
  /// glyph whose ink reaches past its em box is scaled down to fit.
  emBox,
}
