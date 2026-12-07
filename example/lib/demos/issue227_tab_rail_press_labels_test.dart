// Issue #227: the CNTabRail rail style showed icons only, and at the default
// text size a long press named nothing; the name appeared only at
// accessibility sizes, in the Large Content Viewer.
//
// The system vertical tab bar of iPhone Duo grows while pressed and shows
// every item's name under its icon. CNTabRail.showsLabelsWhilePressed (on by
// default) does the same.
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue227
//     [--dart-define=LABELS=false]
//
// Press and hold an item of the rail on the right; slide to another item.

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

class Issue227TabRailPressLabelsTestPage extends StatefulWidget {
  const Issue227TabRailPressLabelsTestPage({
    super.key,
    this.initialLabels = true,
  });

  final bool initialLabels;

  @override
  State<Issue227TabRailPressLabelsTestPage> createState() =>
      _Issue227TabRailPressLabelsTestPageState();
}

class _Issue227TabRailPressLabelsTestPageState
    extends State<Issue227TabRailPressLabelsTestPage> {
  late bool _labels = widget.initialLabels;
  int _index = 0;
  int _taps = 0;

  static const _items = <CNTabBarItem>[
    CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
    CNTabBarItem(label: 'Search', icon: CNSymbol('magnifyingglass')),
    CNTabBarItem(
      label: 'Library',
      icon: CNSymbol('books.vertical'),
      badge: '2',
    ),
    CNTabBarItem(label: 'Profile', icon: CNSymbol('person')),
  ];

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#227 Rail labels on press'),
      ),
      child: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 90, 16),
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Labels while pressed')),
                    CupertinoSwitch(
                      value: _labels,
                      onChanged: (v) => setState(() => _labels = v),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Selected: ${_items[_index].label} · taps: $_taps',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                for (var i = 1; i <= 12; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'Row $i: content beside the rail, which the pressed '
                      'rail draws over.',
                    ),
                  ),
              ],
            ),
            Positioned(
              right: 12,
              bottom: 24,
              child: CNTabRail(
                items: _items,
                currentIndex: _index,
                showsLabelsWhilePressed: _labels,
                onTap: (i) => setState(() {
                  _index = i;
                  _taps++;
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
