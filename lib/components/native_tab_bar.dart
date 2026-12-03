import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../style/sf_symbol.dart';
import '../style/native_list.dart';
import '../utils/version_detector.dart';

/// When the iOS 26 Liquid Glass tab bar collapses to a compact pill.
///
/// Mirrors `UITabBarController.MinimizeBehavior`. Scroll-driven cases
/// ([onScrollDown]/[onScrollUp]) require a tab backed by a [CNNativeList]
/// (iPhone only).
enum CNTabMinimizeBehavior {
  /// System default for the context.
  automatic,

  /// Never minimize; the bar stays fully visible.
  never,

  /// Minimize when scrolling down, expand when scrolling up (iPhone).
  onScrollDown,

  /// Minimize when scrolling up, expand when scrolling down (iPhone).
  onScrollUp,
}

/// The bottom accessory pill that floats above the tab bar and slides inline
/// into it when the bar minimizes (maps to `UITabAccessory`).
class CNTabAccessory {
  /// The text shown in the accessory pill.
  final String text;

  /// Optional leading SF Symbol.
  final CNSymbol? sfSymbol;

  /// Creates a bottom accessory pill.
  const CNTabAccessory({required this.text, this.sfSymbol});
}

/// A configurable native iOS 26 tab bar — the full-screen native take-over
/// (`UITabBarController` via SwiftUI), with **search**, **minimize-on-scroll**,
/// a **bottom accessory**, **native lists**, and optional **Flutter content**
/// per tab — all driven from Dart.
///
/// A tab that wants the minimize behavior must supply a [CNNativeList]
/// (`CNTab(..., nativeList: ...)`) so iOS has a real native scroll view to
/// observe. A tab with no list and no search role hosts your Flutter content
/// (root mode) or a placeholder (modal). Native on iOS 26 and later and on
/// macOS; a no-op elsewhere.
///
/// On macOS the tabs become the window's native sidebar: the window's
/// content is put in an `NSSplitViewController`, with the tabs as sidebar
/// rows (their symbols, badges and selection) and the Flutter view beside
/// them, where it keeps working as before: the system's sidebar, Liquid
/// Glass on macOS 26 and later. The search tab becomes the sidebar's search
/// field:
/// typing selects the search tab and reports the text to `onSearchChanged`,
/// clearing it goes back to the previous tab. A tab with a [CNNativeList]
/// shows that list in place of the Flutter content, under the tab's title;
/// clicking a row calls `onListItemTap`. Every other tab shows the Flutter
/// content, whatever `asRoot` says, and the sidebar is always there
/// (`sidebarOnWideScreens` is implied). The callbacks are the same as on
/// iOS. `bottomAccessory`, `minimizeBehavior` and `unselectedTintColor`
/// have no Mac counterpart and are ignored, and a chevron row pushes no
/// detail page.
/// [disable] (or the close button with `showCloseButton`) puts the window
/// back as it was. The View menu gets the standard Show Sidebar command
/// (Control-Command-S) when the app's menu has none; with a `CNToolbar`, its
/// sidebar toggle and tracking separator apply to this sidebar.
///
/// On iPhone Duo (iOS 27.1, app built with Xcode 27.1) the tab bar moves to
/// the system vertical bar on its own — on the outer display, and in
/// landscape on the inner display. Pass `sidebarOnWideScreens: true` to turn
/// the tabs into a native sidebar on the open inner display: beside the
/// content in landscape, behind a sidebar button in portrait.
///
/// ```dart
/// CNTabBarNative.enable(
///   tabs: [
///     CNTab(title: 'Feed', sfSymbol: CNSymbol('list.bullet'),
///           nativeList: CNNativeList(items: myItems)),
///     CNTab(title: 'Profile', sfSymbol: CNSymbol('person')),
///     CNTab(title: 'Search', isSearchTab: true),
///   ],
///   minimizeBehavior: CNTabMinimizeBehavior.onScrollDown,
///   bottomAccessory: CNTabAccessory(text: 'Now playing', sfSymbol: CNSymbol('music.note')),
/// );
/// ```
class CNTabBarNative {
  static const MethodChannel _channel = MethodChannel('cn_native_tab_bar');

  static bool _enabled = false;
  static bool _hidden = false;
  static void Function(int index)? _onTabSelected;
  static void Function(int tabIndex, int itemIndex)? _onListItemTap;
  static void Function(String query)? _onSearchChanged;
  static VoidCallback? _onAccessoryTap;
  static VoidCallback? _onDismissed;

  /// Whether the tab bar is currently presented.
  static bool get isEnabled => _enabled;

  /// Whether [setHidden] has hidden the bar (on macOS, the sidebar).
  static bool get isHidden => _hidden;

  /// Present the native tab bar configured from [tabs].
  ///
  /// [showCloseButton] false hides the close button in each tab's navigation
  /// bar, for a root-mode app whose tab bar is the whole app; it is then
  /// closed only by [disable]. On macOS the close button is at the trailing
  /// end of a native list's title.
  ///
  /// [isDark] sets the bar's appearance. Null draws it light on iOS and
  /// follows the system on macOS.
  static Future<void> enable({
    required List<CNTab> tabs,
    int selectedIndex = 0,
    CNTabMinimizeBehavior minimizeBehavior = CNTabMinimizeBehavior.onScrollDown,
    CNTabAccessory? bottomAccessory,
    Color? tintColor,
    Color? unselectedTintColor,
    bool? isDark,
    bool asRoot = false,
    bool nativeSearchFilter = true,
    bool sidebarOnWideScreens = false,
    bool showCloseButton = true,
    void Function(int index)? onTabSelected,
    void Function(int tabIndex, int itemIndex)? onListItemTap,
    void Function(String query)? onSearchChanged,
    VoidCallback? onAccessoryTap,
    VoidCallback? onDismissed,
  }) async {
    // iOS 26+ and macOS — no-op elsewhere.
    final mac =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.macOS &&
        PlatformVersion.shouldUseNativeControls;
    if (!mac &&
        (defaultTargetPlatform != TargetPlatform.iOS ||
            !PlatformVersion.shouldUseNativeGlass)) {
      return;
    }
    if (_enabled) return;

    _onTabSelected = onTabSelected;
    _onListItemTap = onListItemTap;
    _onSearchChanged = onSearchChanged;
    _onAccessoryTap = onAccessoryTap;
    _onDismissed = onDismissed;
    _channel.setMethodCallHandler(_handle);

    final args = {
      'tabs': [
        for (final t in tabs)
          {
            'title': t.title,
            'sfSymbol': t.sfSymbol?.name,
            if (t.activeSfSymbol != null)
              'activeSfSymbol': t.activeSfSymbol!.name,
            if (t.sfSymbol?.weight != null)
              'sfSymbolWeight': t.sfSymbol!.weight!.name,
            if ((t.activeSfSymbol ?? t.sfSymbol)?.weight != null)
              'activeSfSymbolWeight':
                  (t.activeSfSymbol ?? t.sfSymbol)!.weight!.name,
            'isSearch': t.isSearchTab,
            if (t.isProminent) 'isProminent': true,
            'badgeCount': t.badgeCount,
            if (t.nativeList != null)
              'nativeList': {
                'items': [for (final i in t.nativeList!.items) _itemMap(i)],
              },
          },
      ],
      'selectedIndex': selectedIndex,
      'minimizeBehavior': minimizeBehavior.name,
      if (bottomAccessory != null)
        'bottomAccessory': _accessoryMap(bottomAccessory),
      if (tintColor != null) 'tint': tintColor.toARGB32(),
      if (unselectedTintColor != null)
        'unselectedTint': unselectedTintColor.toARGB32(),
      // Missing means light on iOS and the system's appearance on macOS.
      if (isDark != null) 'isDark': isDark,
      'asRoot': asRoot,
      'nativeSearchFilter': nativeSearchFilter,
      'sidebar': sidebarOnWideScreens,
      'showCloseButton': showCloseButton,
    };
    if (mac) {
      try {
        await _channel.invokeMethod('enable', args);
      } on PlatformException {
        // No window to put the sidebar in (a headless engine).
        _reset();
        return;
      }
    } else {
      await _channel.invokeMethod('enable', args);
    }

    _enabled = true;
    _hidden = false;
  }

  /// Dismiss the native tab bar and return to the Flutter app.
  ///
  /// The bar (on macOS the sidebar) is native and stays up after the route
  /// that showed it is popped: call this from that page's `dispose`.
  ///
  /// On macOS this also removes a sidebar left by the app before a hot
  /// restart, which the restarted Dart side does not know about.
  static Future<void> disable() async {
    final mac = !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
    if (!_enabled && !mac) return;
    try {
      await _channel.invokeMethod('disable');
    } on MissingPluginException {
      // A macOS host without the plugin's native side.
    }
    _reset();
  }

  // ── Mutators: change the bar after enable() ──────────────────────────────

  /// Replace the native list items of the tab at [tabIndex].
  ///
  /// Use this for async/dynamic data and pagination (append by passing the
  /// full new list).
  static Future<void> setItems({
    required int tabIndex,
    required List<CNListItem> items,
  }) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setItems', {
      'tabIndex': tabIndex,
      'items': [for (final i in items) _itemMap(i)],
    });
  }

  /// Programmatically select the tab at [index].
  static Future<void> setSelectedIndex(int index) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setSelectedIndex', {'index': index});
  }

  /// Update badge counts per tab (null/0 clears a badge).
  static Future<void> setBadgeCounts(List<int?> badgeCounts) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setBadgeCounts', {'badgeCounts': badgeCounts});
  }

  /// Show, update, or hide the bottom accessory (pass null to hide).
  ///
  /// Useful to hide the accessory on certain tabs/screens (e.g. call from
  /// [onTabSelected], or before pushing a screen that shouldn't show it).
  static Future<void> setBottomAccessory(CNTabAccessory? accessory) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setBottomAccessory', {
      if (accessory != null) 'bottomAccessory': _accessoryMap(accessory),
    });
  }

  /// Hide the tab bar, or show it again, for a page that should have the
  /// whole screen.
  ///
  /// Flutter pushes its pages inside the one Flutter view, so the bar can't
  /// see them and stays on screen for every route. Hide it for a full-screen
  /// page (an image viewer, a `fullscreenDialog`) and show it again when the
  /// page goes, as `hidesBottomBarWhenPushed` does in UIKit. A
  /// [NavigatorObserver] can do it for the routes that ask for it:
  ///
  /// ```dart
  /// class HideTabBarObserver extends NavigatorObserver {
  ///   void _sync(Route<dynamic>? top) => CNTabBarNative.setHidden(
  ///         top is PageRoute && top.fullscreenDialog,
  ///       );
  ///
  ///   @override
  ///   void didPush(Route route, Route? previousRoute) => _sync(route);
  ///   @override
  ///   void didPop(Route route, Route? previousRoute) => _sync(previousRoute);
  /// }
  /// ```
  ///
  /// With [animated] the bar animates away and back as SwiftUI's
  /// `toolbarVisibility(_:for: .tabBar)` does it (a fade on iOS 26). The
  /// bottom accessory goes with it, and on iPhone Duo the system vertical
  /// bar does too. While it is hidden, Flutter's bottom padding leaves out
  /// the bar and the accessory (`MediaQuery.paddingOf(context).bottom` is
  /// the home indicator's alone), in every tab. The bar is visible again
  /// after [enable].
  ///
  /// On macOS the sidebar collapses, and expands again on `setHidden(false)`
  /// only if this collapsed it: a sidebar the user closed stays closed.
  static Future<void> setHidden(bool hidden, {bool animated = true}) async {
    if (!_enabled) return;
    _hidden = hidden;
    await _channel.invokeMethod('setHidden', {
      'hidden': hidden,
      'animated': animated,
    });
  }

  /// Update the selected-tab tint color.
  static Future<void> setStyle({Color? tintColor}) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setStyle', {
      if (tintColor != null) 'tint': tintColor.toARGB32(),
    });
  }

  /// Switch between light and dark appearance.
  static Future<void> setBrightness({required bool isDark}) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setBrightness', {'isDark': isDark});
  }

  /// Change when the tab bar minimizes.
  static Future<void> setMinimizeBehavior(
    CNTabMinimizeBehavior behavior,
  ) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setMinimizeBehavior', {
      'behavior': behavior.name,
    });
  }

  /// Set the search field's text programmatically.
  static Future<void> setSearchText(String text) async {
    if (!_enabled) return;
    await _channel.invokeMethod('setSearchText', {'text': text});
  }

  /// Select the search tab.
  static Future<void> activateSearch() async {
    if (!_enabled) return;
    await _channel.invokeMethod('activateSearch');
  }

  /// Clear the current search query.
  static Future<void> deactivateSearch() async {
    if (!_enabled) return;
    await _channel.invokeMethod('deactivateSearch');
  }

  static Map<String, dynamic> _itemMap(CNListItem i) => {
    'title': i.title,
    if (i.subtitle != null) 'subtitle': i.subtitle,
    if (i.leadingSymbol != null) 'leadingSfSymbol': i.leadingSymbol!.name,
    if (i.leadingSymbol?.weight != null)
      'leadingSfSymbolWeight': i.leadingSymbol!.weight!.name,
    'showChevron': i.showChevron,
  };

  static Map<String, dynamic> _accessoryMap(CNTabAccessory a) => {
    'text': a.text,
    if (a.sfSymbol != null) 'sfSymbol': a.sfSymbol!.name,
    if (a.sfSymbol?.weight != null) 'sfSymbolWeight': a.sfSymbol!.weight!.name,
  };

  static Future<dynamic> _handle(MethodCall call) async {
    final args = call.arguments;
    switch (call.method) {
      case 'onTabSelected':
        _onTabSelected?.call(args['index'] as int);
        break;
      case 'onListItemTap':
        _onListItemTap?.call(args['tabIndex'] as int, args['itemIndex'] as int);
        break;
      case 'onSearchChanged':
        _onSearchChanged?.call(args['query'] as String);
        break;
      case 'onAccessoryTap':
        _onAccessoryTap?.call();
        break;
      case 'onDismissed':
        // The bar was dismissed natively (e.g. the Close button). Notify the
        // app, then reset so a later enable() works again.
        final cb = _onDismissed;
        _reset();
        cb?.call();
        break;
    }
  }

  static void _reset() {
    _enabled = false;
    _hidden = false;
    _onTabSelected = null;
    _onListItemTap = null;
    _onSearchChanged = null;
    _onAccessoryTap = null;
    _onDismissed = null;
    _channel.setMethodCallHandler(null);
  }
}

/// Configuration for a native tab in [CNTabBarNative].
///
/// Each tab can have a title, SF Symbol icon, an optional badge, an optional
/// [CNNativeList] (which makes it drive minimize-on-scroll), and can be marked
/// as the search tab.
class CNTab {
  /// The title of the tab (shown below the icon).
  final String title;

  /// SF Symbol for the tab icon (unselected state).
  final CNSymbol? sfSymbol;

  /// SF Symbol for the tab icon while the tab is selected. Defaults to
  /// [sfSymbol].
  ///
  /// The native tab bar already draws symbols filled, so `house.fill` looks
  /// the same as `house`; use a different symbol to mark the selected tab.
  final CNSymbol? activeSfSymbol;

  /// Whether this tab is the search tab.
  ///
  /// Only one tab should be marked as a search tab. On iOS 26 it renders as the
  /// detached search button that morphs into a search field.
  final bool isSearchTab;

  /// Whether this tab is the prominent one (iOS 27+).
  ///
  /// iOS 27 draws a prominent tab apart from the others, as a glass circle
  /// with its icon at the trailing end of the bar, for the tab users reach
  /// for most, such as composing something new; a search tab then sits with
  /// the other tabs. It still selects like any tab. Below iOS 27, and in apps
  /// built with an SDK older than iOS 27, it is a regular tab. Only one tab
  /// should be prominent, and not the search tab.
  final bool isProminent;

  /// Badge count to display on the tab.
  final int? badgeCount;

  /// Optional native list content for this tab.
  ///
  /// When set, the tab's content is rendered as a native scrollable list,
  /// which is what allows [CNTabBarNative] to drive the iOS 26
  /// minimize-on-scroll behavior.
  final CNNativeList? nativeList;

  /// Creates a tab configuration for [CNTabBarNative].
  const CNTab({
    required this.title,
    this.sfSymbol,
    this.activeSfSymbol,
    this.isSearchTab = false,
    this.isProminent = false,
    this.badgeCount,
    this.nativeList,
  });
}
