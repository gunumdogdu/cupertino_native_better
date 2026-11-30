import 'package:cupertino_ui/cupertino_ui.dart' as ui;
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

// An app builds on Flutter's own Cupertino library
// (`package:flutter/cupertino.dart`) or, since Flutter 3.47, on
// `package:cupertino_ui`. From cupertino_ui 0.0.2 on, the two are separate
// copies: a theme or localizations an app sets through one aren't found
// through the other. cupertino_ui 0.0.1, which pub picks below Flutter 3.44,
// re-exports Flutter's library, so there is only one.
//
// The widgets are written against Flutter's library. These helpers read the
// theme an app sets through either; the nearest one wins (#211).

/// Whether cupertino_ui has its own copy of the library.
final bool _separateCopies = ui.CupertinoTheme != CupertinoTheme;

/// Whether the nearest Cupertino theme above [context] is cupertino_ui's.
///
/// `CupertinoApp` and Material's `Theme` each put a `CupertinoTheme` in the
/// tree, from the library they come from.
bool usesCupertinoUiTheme(BuildContext context) {
  if (!_separateCopies) return false;
  var modern = false;
  context.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is ui.CupertinoTheme) {
      modern = true;
      return false;
    }
    return widget is! CupertinoTheme;
  });
  return modern;
}

/// The nearest Cupertino theme, resolved for [context], as Flutter's type.
///
/// Each library resolves only its own dynamic colors, so a theme from one
/// with colors from the other (`CupertinoColors.systemRed` from Flutter's
/// library in a cupertino_ui theme) has its colors resolved here.
CupertinoThemeData cupertinoThemeOf(BuildContext context) {
  if (!_separateCopies) return CupertinoTheme.of(context);
  final theme = usesCupertinoUiTheme(context)
      ? _toFlutterTheme(ui.CupertinoTheme.of(context))
      : CupertinoTheme.of(context);
  Color? resolve(Color? color) =>
      color == null ? null : resolveCupertinoColor(color, context);
  return theme.copyWith(
    primaryColor: resolve(theme.primaryColor),
    primaryContrastingColor: resolve(theme.primaryContrastingColor),
    barBackgroundColor: resolve(theme.barBackgroundColor),
    scaffoldBackgroundColor: resolve(theme.scaffoldBackgroundColor),
    selectionHandleColor: resolve(theme.selectionHandleColor),
  );
}

/// The brightness of the nearest Cupertino theme, or the platform's when the
/// theme sets none.
Brightness cupertinoBrightnessOf(BuildContext context) =>
    usesCupertinoUiTheme(context)
    ? ui.CupertinoTheme.brightnessOf(context)
    : CupertinoTheme.brightnessOf(context);

/// The brightness the nearest Cupertino theme sets, or null when it follows
/// the platform.
Brightness? cupertinoThemeBrightness(BuildContext context) =>
    usesCupertinoUiTheme(context)
    ? ui.CupertinoTheme.of(context).brightness
    : CupertinoTheme.of(context).brightness;

/// [color] resolved for [context], as `CupertinoDynamicColor.resolve` does,
/// with the brightness of the nearest Cupertino theme. A dynamic color from
/// either library is resolved; any other color is returned as it is.
Color resolveCupertinoColor(Color color, BuildContext context) {
  if (!_separateCopies) return CupertinoDynamicColor.resolve(color, context);
  final modern = usesCupertinoUiTheme(context);
  if (color is CupertinoDynamicColor) {
    if (!modern) return CupertinoDynamicColor.resolve(color, context);
    return _pick(context, [
      color.color,
      color.darkColor,
      color.highContrastColor,
      color.darkHighContrastColor,
      color.elevatedColor,
      color.darkElevatedColor,
      color.highContrastElevatedColor,
      color.darkHighContrastElevatedColor,
    ]);
  }
  if (color is ui.CupertinoDynamicColor) {
    if (modern) return ui.CupertinoDynamicColor.resolve(color, context);
    return _pick(context, [
      color.color,
      color.darkColor,
      color.highContrastColor,
      color.darkHighContrastColor,
      color.elevatedColor,
      color.darkElevatedColor,
      color.highContrastElevatedColor,
      color.darkHighContrastElevatedColor,
    ]);
  }
  return color;
}

/// The variant of a dynamic color from the other library for [context]:
/// [variants] in the order light, dark, high contrast, dark high contrast,
/// then the same four elevated.
Color _pick(BuildContext context, List<Color> variants) {
  final dark = cupertinoBrightnessOf(context) == Brightness.dark;
  final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
  // A modal from either library raises the level of what it shows.
  final elevated =
      ui.CupertinoUserInterfaceLevel.maybeOf(context) ==
          ui.CupertinoUserInterfaceLevelData.elevated ||
      CupertinoUserInterfaceLevel.maybeOf(context) ==
          CupertinoUserInterfaceLevelData.elevated;
  return variants[(dark ? 1 : 0) + (highContrast ? 2 : 0) + (elevated ? 4 : 0)];
}

/// [resolveCupertinoColor] as a method, in place of `resolveFrom`.
extension CNResolveCupertinoColor on Color {
  /// This color resolved for [context] with the brightness of the nearest
  /// Cupertino theme, whichever library it comes from.
  Color resolveFor(BuildContext context) =>
      resolveCupertinoColor(this, context);
}

/// Flutter's Cupertino localizations, or the default English ones when the
/// app registered none, as an app built on cupertino_ui does.
CupertinoLocalizations cupertinoLocalizationsOf(BuildContext context) =>
    Localizations.of<CupertinoLocalizations>(context, CupertinoLocalizations) ??
    const DefaultCupertinoLocalizations();

/// Gives Flutter's own Cupertino widgets in [child], such as the fallbacks
/// off Apple platforms, the app's theme and localizations when the app is
/// built on cupertino_ui. Otherwise [child] is returned as it is.
///
/// Without localizations, as in an app built on cupertino_ui, the default
/// English ones are added: a tab bar, date picker or alert would throw.
class CNCupertinoScope extends StatelessWidget {
  /// Creates a scope for [child].
  const CNCupertinoScope({super.key, required this.child});

  /// The widgets that read Flutter's own theme and localizations.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    var result = child;
    final hasLocalizations =
        Localizations.of<CupertinoLocalizations>(
          context,
          CupertinoLocalizations,
        ) !=
        null;
    if (!hasLocalizations && Localizations.maybeLocaleOf(context) != null) {
      result = Localizations.override(
        context: context,
        delegates: const [DefaultCupertinoLocalizations.delegate],
        child: result,
      );
    }
    if (usesCupertinoUiTheme(context)) {
      result = CupertinoTheme(data: cupertinoThemeOf(context), child: result);
    }
    return result;
  }
}

/// [theme] from cupertino_ui as Flutter's type, as Flutter's own
/// `CupertinoUiCompatibilityBridge` maps it.
CupertinoThemeData _toFlutterTheme(ui.CupertinoThemeData theme) {
  final text = theme.textTheme;
  return CupertinoThemeData(
    brightness: theme.brightness,
    primaryColor: theme.primaryColor,
    primaryContrastingColor: theme.primaryContrastingColor,
    barBackgroundColor: theme.barBackgroundColor,
    scaffoldBackgroundColor: theme.scaffoldBackgroundColor,
    selectionHandleColor: theme.selectionHandleColor,
    applyThemeToAll: theme.applyThemeToAll,
    textTheme: CupertinoTextThemeData(
      primaryColor: theme.primaryColor,
      textStyle: text.textStyle,
      actionTextStyle: text.actionTextStyle,
      actionSmallTextStyle: text.actionSmallTextStyle,
      tabLabelTextStyle: text.tabLabelTextStyle,
      navTitleTextStyle: text.navTitleTextStyle,
      navLargeTitleTextStyle: text.navLargeTitleTextStyle,
      navActionTextStyle: text.navActionTextStyle,
      pickerTextStyle: text.pickerTextStyle,
      dateTimePickerTextStyle: text.dateTimePickerTextStyle,
    ),
  );
}
