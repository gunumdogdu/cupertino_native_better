import 'package:flutter/widgets.dart';

import 'cupertino_ui_bridge.dart';

/// Utility class for accessing theme data with fallback support.
///
/// This class provides methods to access theme properties that work
/// even when CupertinoApp is not in the widget tree (e.g., when using
/// MaterialApp with autoroute or other routing solutions).
///
/// It reads the theme of an app built on Flutter's own Cupertino and
/// Material libraries or on `package:cupertino_ui` and `package:material_ui`:
/// the nearest Cupertino theme wins.
class ThemeHelper {
  /// Gets the brightness (light/dark mode) from the theme.
  ///
  /// Uses the CupertinoTheme brightness when one is set. Under a MaterialApp
  /// that is the Material theme's brightness. When the theme sets none (a
  /// CupertinoApp following the system), falls back to the platform
  /// brightness.
  static Brightness getBrightness(BuildContext context) =>
      cupertinoBrightnessOf(context);

  /// Gets the primary/accent color from the theme.
  ///
  /// The primary color of the nearest Cupertino theme: a `CupertinoApp`'s,
  /// or under a `MaterialApp` the one Material derives from its color
  /// scheme. System blue when there is no theme.
  static Color getPrimaryColor(BuildContext context) =>
      cupertinoThemeOf(context).primaryColor;

  /// Checks if the current theme is dark mode.
  static bool isDark(BuildContext context) {
    return getBrightness(context) == Brightness.dark;
  }

  /// Whether the theme itself is dark, or null when the theme sets no
  /// brightness and follows the system.
  ///
  /// For native modals: a style set when one opens stays until it closes, so
  /// a modal that should follow the system gets none.
  static bool? themeIsDark(BuildContext context) {
    final brightness = cupertinoThemeBrightness(context);
    return brightness == null ? null : brightness == Brightness.dark;
  }
}
