import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

/// Issue #267: on the iOS 26 bar, the dot of a `CNTabBarItem.dotBadge` item
/// jumped when another tab was pressed, and came back about a second later.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/267
///
/// The reporter's example: four tabs, the dot on Inbox, Home selected.
///
///  * Press Search for about 0.3 s, then Home the same way. The selection
///    passes over Inbox both times without selecting it; the dot should not
///    move.
///  * *Dots on all* puts a dot on every item, so also on the selected one
///    and on the pressed one.
class Issue267DotBadgePressTestPage extends StatefulWidget {
  const Issue267DotBadgePressTestPage({super.key});

  @override
  State<Issue267DotBadgePressTestPage> createState() =>
      _Issue267DotBadgePressTestPageState();
}

class _Issue267DotBadgePressTestPageState
    extends State<Issue267DotBadgePressTestPage> {
  int _index = 0;
  bool _all = false;
  bool _split = false;
  bool _rtl = false;
  bool _landscape = false;

  @override
  void dispose() {
    if (_landscape) SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  CNTabBarItem _item(String label, String icon, {bool dot = false}) =>
      CNTabBarItem(
        label: label,
        icon: CNSymbol(icon),
        badge: dot || _all ? CNTabBarItem.dotBadge : null,
      );

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Tab $_index'),
                CupertinoButton(
                  onPressed: () => setState(() => _all = !_all),
                  child: Text(_all ? 'Dot on Inbox only' : 'Dots on all'),
                ),
                CupertinoButton(
                  onPressed: () => setState(() => _split = !_split),
                  child: Text(_split ? 'One capsule' : 'Split'),
                ),
                CupertinoButton(
                  onPressed: () => setState(() => _rtl = !_rtl),
                  child: Text(_rtl ? 'Left to right' : 'Right to left'),
                ),
                CupertinoButton(
                  onPressed: () {
                    setState(() => _landscape = !_landscape);
                    SystemChrome.setPreferredOrientations([
                      _landscape
                          ? DeviceOrientation.landscapeRight
                          : DeviceOrientation.portraitUp,
                    ]);
                  },
                  child: Text(_landscape ? 'Portrait' : 'Landscape'),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Directionality(
              textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
              child: CNTabBar(
                currentIndex: _index,
                split: _split,
                onTap: (i) => setState(() => _index = i),
                items: [
                  _item('Home', 'house'),
                  _item('Inbox', 'tray', dot: true),
                  _item('Search', 'magnifyingglass'),
                  _item('Settings', 'gearshape'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
