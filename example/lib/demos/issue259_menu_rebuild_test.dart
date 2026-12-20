import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #259: a menu's action is read when the user picks it, so a rebuild
/// while the menu is open runs a different action than the one shown.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/259
/// Reported by @bernd70.
///
/// ### The claim
///
/// `CNContextMenu` builds its menu from `items` when it opens, but calls the
/// `onSelected` of the latest build. If the parent rebuilds while the menu is
/// open, with a new label and a new callback, the user picks the label they
/// saw and gets the new callback.
///
/// ### How this screen checks it
///
/// Every [_flipEvery] the page flips between "Exclude day" and "Include
/// day", and rebuilds every menu with that label and a callback that reports
/// the label it was built with. The flips follow the clock ("Exclude day"
/// while the seconds since the epoch, divided by `FLIP`, are even), so a UI
/// test can open a menu in one window and pick in the next. Open a menu, wait for the flip (the line at
/// the top changes), then pick the item. **Works:** "Ran" names the label
/// the open menu showed. **Broken:** it names the other one.
///
/// The menus: `CNContextMenu` (long press), `CNContextMenu` with
/// `showsPreview`, `CNPopupMenuButton`, a `CNGlassButtonGroup` popup button,
/// a `CNToolbarMenu`, and a `CNTabBarItem` with `menuItems` (the `+` tab).
class Issue259MenuRebuildTestPage extends StatefulWidget {
  /// Creates the page.
  const Issue259MenuRebuildTestPage({super.key});

  @override
  State<Issue259MenuRebuildTestPage> createState() =>
      _Issue259MenuRebuildTestPageState();
}

const _flipSeconds = int.fromEnvironment('FLIP', defaultValue: 4);
const _flipEvery = Duration(seconds: _flipSeconds);

class _Issue259MenuRebuildTestPageState
    extends State<Issue259MenuRebuildTestPage> {
  bool _excluded = false;
  int _flips = 0;
  String _ran = '—';
  Timer? _timer;

  static bool _excludedNow() =>
      DateTime.now().millisecondsSinceEpoch ~/ _flipEvery.inMilliseconds % 2 ==
      1;

  @override
  void initState() {
    super.initState();
    _excluded = _excludedNow();
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      final excluded = _excludedNow();
      if (excluded == _excluded) return;
      setState(() {
        _excluded = excluded;
        _flips++;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _report(String menu, String shown) {
    // ignore: avoid_print
    print('CNB_RAN $menu: $shown');
    setState(() => _ran = '$menu: $shown');
  }

  @override
  Widget build(BuildContext context) {
    // The label this build shows, and what its callbacks report.
    final shown = _excluded ? 'Include day' : 'Exclude day';
    List<CNPopupMenuEntry> items() => [CNPopupMenuItem(label: shown)];

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#259 menu rebuilt while open'),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Now: $shown (flip $_flips)',
                    style: const TextStyle(fontSize: 17),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ran: $_ran',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CNContextMenu(
                    items: items(),
                    onSelected: (_) => _report('context', shown),
                    child: const _Box('Context menu (long press)'),
                  ),
                  const SizedBox(height: 12),
                  CNContextMenu(
                    items: items(),
                    showsPreview: true,
                    onSelected: (_) => _report('preview', shown),
                    child: const _Box('Context menu with preview'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CNPopupMenuButton(
                        buttonLabel: 'Popup',
                        items: items(),
                        onSelected: (_) => _report('popup', shown),
                      ),
                      const SizedBox(width: 16),
                      CNGlassButtonGroup(
                        buttons: [
                          CNButtonData.popup(
                            icon: const CNSymbol('ellipsis', size: 18),
                            popupItems: [CNButtonDataPopupItem(label: shown)],
                            onMenuSelected: (_) => _report('group', shown),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CNToolbar(
                    items: [
                      CNToolbarMenu(
                        id: 'day',
                        label: 'Toolbar',
                        icon: const CNSymbol('calendar'),
                        items: items(),
                        onSelected: (_) => _report('toolbar', shown),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: CNTabBar(
                items: [
                  const CNTabBarItem(
                    label: 'Home',
                    icon: CNSymbol('house.fill'),
                  ),
                  CNTabBarItem(
                    icon: const CNSymbol('plus'),
                    menuItems: items(),
                  ),
                ],
                currentIndex: 0,
                onTap: (_) {},
                onMenuSelected: (_, _) => _report('tab bar', shown),
                split: true,
                rightCount: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey5.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(title),
    );
  }
}
