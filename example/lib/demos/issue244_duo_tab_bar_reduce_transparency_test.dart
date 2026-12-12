import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart'; // ignore: deprecated_member_use

/// #244: on iPhone Duo, with Reduce Transparency on, the system vertical
/// tab bar's column of `CNTabBarNative` (asRoot) turned solid white over the
/// app's own background once the bar had been hidden and shown again. That
/// white is a backing view UIKit adds behind the bar; while a Flutter tab
/// shows, the package now keeps it transparent.
///
/// Run on the iPhone Duo simulator, turn Reduce Transparency on (Settings ›
/// Accessibility › Display & Text Size), then hide and show the bar a few
/// times. The column must stay green. The Calendar tab is a native list,
/// where UIKit's backing view is kept as UIKit draws it.
///
///   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue244
///     [--dart-define=DARK=true]
class Issue244DuoTabBarReduceTransparencyTestPage extends StatefulWidget {
  const Issue244DuoTabBarReduceTransparencyTestPage({
    super.key,
    this.dark = false,
  });

  /// The app in dark mode, to see the column in its dark colour.
  final bool dark;

  @override
  State<Issue244DuoTabBarReduceTransparencyTestPage> createState() =>
      _Issue244DuoTabBarReduceTransparencyTestPageState();
}

class _Issue244DuoTabBarReduceTransparencyTestPageState
    extends State<Issue244DuoTabBarReduceTransparencyTestPage> {
  static const _green = Color(0xFF0B5A32);

  @override
  void initState() {
    super.initState();
    CNAccessibility.ensureInitialized();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      CNTabBarNative.enable(
        asRoot: true,
        showCloseButton: false,
        minimizeBehavior: CNTabMinimizeBehavior.never,
        isDark: widget.dark,
        onTabSelected: (_) {},
        tabs: const [
          CNTab(title: 'Home', sfSymbol: CNSymbol('house')),
          CNTab(
            title: 'Calendar',
            sfSymbol: CNSymbol('calendar'),
            nativeList: CNNativeList(
              items: [
                CNListItem(title: 'Today'),
                CNListItem(title: 'Tomorrow'),
                CNListItem(title: 'Next week'),
              ],
            ),
          ),
          CNTab(title: 'Profile', sfSymbol: CNSymbol('person')),
        ],
      );
    });
  }

  Future<void> _hideThenShow() async {
    await CNTabBarNative.setHidden(true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    await CNTabBarNative.setHidden(false);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: _green,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: CNAccessibility.reduceTransparency,
                builder: (context, reduced, _) => Text(
                  'Reduce Transparency: ${reduced ? 'on' : 'off'}',
                  style: const TextStyle(color: CupertinoColors.white),
                ),
              ),
              const SizedBox(height: 16),
              CupertinoButton.filled(
                onPressed: _hideThenShow,
                child: const Text('Hide, then show the tab bar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
