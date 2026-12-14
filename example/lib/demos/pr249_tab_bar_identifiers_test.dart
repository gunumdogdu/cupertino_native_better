import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// PR #249: `CNTabBarItem.accessibilityIdentifier`, what UI tests
/// (XCUITest, Appium) find a tab by.
///
/// PR: https://github.com/gunumdogdu/cupertino_native_better/pull/249
/// By @abdallah-odeh.
///
/// ### How this screen checks it
///
/// Pick a bar (plain, split, with a search tab). Every item has an
/// identifier `tab_<name>`; Compose is an action item (`onPressed`) and
/// Settings is icon-only, named by `semanticLabel`. An XCUITest finds each
/// item by `app.buttons["tab_<name>"]`, checks it matches one element, taps
/// it and reads the line under the switches. **Works:** every identifier
/// matches one button, a tab tap changes `selected`, a Compose tap counts up
/// `actions` and leaves `selected` alone. **Identifiers** off sends the items
/// without them: no button keeps one.
class Pr249TabBarIdentifiersTestPage extends StatefulWidget {
  const Pr249TabBarIdentifiersTestPage({super.key, this.initialKind = 0});

  /// 0 plain, 1 split, 2 with a search tab.
  final int initialKind;

  @override
  State<Pr249TabBarIdentifiersTestPage> createState() =>
      _Pr249TabBarIdentifiersTestPageState();
}

class _Pr249TabBarIdentifiersTestPageState
    extends State<Pr249TabBarIdentifiersTestPage> {
  late int _kind = widget.initialKind;
  int _tab = 0;
  int _actions = 0;
  bool _ids = true;

  String? _id(String name) => _ids ? 'tab_$name' : null;

  CNTabBarItem _compose() => CNTabBarItem(
    label: 'Compose',
    icon: const CNSymbol('square.and.pencil'),
    accessibilityIdentifier: _id('compose'),
    onPressed: () => setState(() => _actions++),
  );

  List<CNTabBarItem> _items() => <CNTabBarItem>[
    CNTabBarItem(
      label: 'Inbox',
      icon: const CNSymbol('tray'),
      accessibilityIdentifier: _id('inbox'),
    ),
    CNTabBarItem(
      label: 'Archive',
      icon: const CNSymbol('archivebox'),
      accessibilityIdentifier: _id('archive'),
    ),
    if (_kind != 1)
      CNTabBarItem(
        icon: const CNSymbol('gearshape'),
        semanticLabel: 'Settings',
        accessibilityIdentifier: _id('settings'),
      ),
    if (_kind != 2) _compose(),
  ];

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('PR #249: tab identifiers'),
      ),
      child: Stack(
        children: <Widget>[
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                CupertinoSlidingSegmentedControl<int>(
                  groupValue: _kind,
                  onValueChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _kind = v;
                      _tab = 0;
                    });
                  },
                  children: const <int, Widget>{
                    0: Text('Plain'),
                    1: Text('Split'),
                    2: Text('Search'),
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    const Expanded(child: Text('Identifiers')),
                    CupertinoSwitch(
                      value: _ids,
                      onChanged: (v) => setState(() => _ids = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'selected: $_tab · actions: $_actions · ids: $_ids',
                  style: const TextStyle(fontFamily: 'Menlo', fontSize: 13),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: CNTabBar(
              key: ValueKey<int>(_kind),
              split: _kind == 1,
              rightCount: 1,
              items: _items(),
              currentIndex: _tab,
              onTap: (i) => setState(() => _tab = i),
              searchItem: _kind == 2 ? const CNTabBarSearchItem() : null,
            ),
          ),
        ],
      ),
    );
  }
}
