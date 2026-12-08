import 'package:flutter/widgets.dart';

import 'sf_symbol.dart';

/// A single row in a [CNNativeList].
///
/// Rows are rendered **natively** (so the list is a real `UIScrollView` that
/// can drive the iOS 26 tab bar minimize). They are configured from Dart data,
/// but are limited to this model — not arbitrary Flutter widgets.
class CNListItem {
  /// Primary text.
  final String title;

  /// Optional secondary (subtitle) text.
  final String? subtitle;

  /// Optional leading SF Symbol shown in a rounded container.
  final CNSymbol? leadingSymbol;

  /// Optional leading image, drawn as a circle, such as a contact photo.
  ///
  /// Shown by `CNNativeSheet` rows; takes precedence over [leadingSymbol].
  final CNImageAsset? leadingImage;

  /// Optional text at the trailing end of the title row, such as a distance.
  ///
  /// Shown by `CNNativeSheet` rows.
  final String? trailingText;

  /// Whether to show a trailing chevron.
  final bool showChevron;

  /// The title's size in logical pixels, or null for the list's own.
  ///
  /// Shown by `CNPopover` rows, over `rowFontSize`.
  final double? titleFontSize;

  /// The title's weight, or null for the list's own.
  ///
  /// Shown by `CNPopover` rows, over `rowFontWeight`.
  final FontWeight? titleFontWeight;

  /// The title's colour, or null for the system label colour.
  ///
  /// Shown by `CNPopover` rows. A disabled row still looks disabled.
  final Color? titleColor;

  /// Creates a row for a [CNNativeList].
  const CNListItem({
    required this.title,
    this.subtitle,
    this.leadingSymbol,
    this.leadingImage,
    this.trailingText,
    this.showChevron = false,
    this.titleFontSize,
    this.titleFontWeight,
    this.titleColor,
  }) : assert(titleFontSize == null || titleFontSize > 0);
}

/// A natively-rendered, scrollable list used as the content of a tab.
///
/// Attach one to a `CNTab` (via `nativeList:`) when that tab should drive the
/// iOS 26 minimize-on-scroll behavior — iOS only minimizes the tab bar when it
/// observes a real native scroll view, which a Flutter list cannot provide.
class CNNativeList {
  /// The rows to render, top to bottom.
  final List<CNListItem> items;

  /// Creates a native list from [items].
  const CNNativeList({required this.items});
}
