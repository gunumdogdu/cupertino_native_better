import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #218 (its second request): `CNSymbol.weight`.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/218
/// Requested by @IzLionel.
///
/// ### The request
///
/// `CNSymbol` takes a size but no weight, so a glass button with
/// `CNSymbol('chevron.backward', size: 17)` draws a thinner chevron than the
/// system's own back button, which is semibold.
///
/// ### How this screen shows it
///
/// Each component that takes a `CNSymbol` draws one symbol at
/// [CNSymbolWeight.ultraLight] and one at [CNSymbolWeight.black], side by
/// side, so a path that drops the weight shows two equal symbols. The first
/// row has the reporter's case: the back chevron at the default weight and
/// at semibold.
///
/// **Native tab bar** opens `CNTabBarNative` with light and heavy tabs, a
/// heavy accessory symbol and rows with light and heavy symbols.
///
/// AUTO (probe `symbolweight`) prints `CNB_SHOT 218w-page`, opens the native
/// tab bar (`218w-tabs`), selects the second tab (`218w-tabs2`) and closes
/// it again.
class Issue218SymbolWeightTestPage extends StatefulWidget {
  /// Creates the page.
  const Issue218SymbolWeightTestPage({super.key, this.autoCycle = false});

  /// Runs the automatic sequence.
  final bool autoCycle;

  @override
  State<Issue218SymbolWeightTestPage> createState() =>
      _Issue218SymbolWeightTestPageState();
}

const _thin = CNSymbolWeight.ultraLight;
const _thick = CNSymbolWeight.black;

class _Issue218SymbolWeightTestPageState
    extends State<Issue218SymbolWeightTestPage> {
  int _segment = 0;
  int _tab = 0;
  String _picked = 'none';

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  @override
  void dispose() {
    CNTabBarNative.disable();
    super.dispose();
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    debugPrint('CNB_SHOT 218w-page');
    await Future<void>.delayed(const Duration(seconds: 3));
    await _openTabBar();
    await Future<void>.delayed(const Duration(seconds: 3));
    debugPrint('CNB_SHOT 218w-tabs');
    await Future<void>.delayed(const Duration(seconds: 3));
    await CNTabBarNative.setSelectedIndex(1);
    await Future<void>.delayed(const Duration(seconds: 2));
    debugPrint('CNB_SHOT 218w-tabs2');
    await Future<void>.delayed(const Duration(seconds: 3));
    await CNTabBarNative.disable();
    await Future<void>.delayed(const Duration(seconds: 2));
    debugPrint('CNB_SHOT 218w-closed');
    debugPrint('CNB_DONE 218w');
  }

  Future<void> _openTabBar() => CNTabBarNative.enable(
    tabs: const [
      CNTab(
        title: 'Thin',
        sfSymbol: CNSymbol('house', weight: _thin),
        nativeList: CNNativeList(
          items: [
            CNListItem(
              title: 'Thin row',
              leadingSymbol: CNSymbol('star', weight: _thin),
            ),
            CNListItem(
              title: 'Black row',
              leadingSymbol: CNSymbol('star', weight: _thick),
            ),
          ],
        ),
      ),
      CNTab(
        title: 'Black',
        sfSymbol: CNSymbol('house', weight: _thick),
        nativeList: CNNativeList(items: [CNListItem(title: 'Second tab')]),
      ),
      CNTab(title: 'Default', sfSymbol: CNSymbol('house')),
    ],
    bottomAccessory: const CNTabAccessory(
      text: 'Black accessory',
      sfSymbol: CNSymbol('music.note', weight: _thick),
    ),
  );

  Widget _row(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(title, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _pair(Widget thin, Widget thick) =>
      Row(children: [thin, const SizedBox(width: 16), thick]);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#218: Symbol weight'),
      ),
      child: SafeArea(
        child: ListView(
          children: [
            _row(
              'Back chevron\n17 pt: default, semibold',
              _pair(
                CNButton.icon(
                  icon: const CNSymbol('chevron.backward', size: 17),
                  onPressed: () {},
                ),
                CNButton.icon(
                  icon: const CNSymbol(
                    'chevron.backward',
                    size: 17,
                    weight: CNSymbolWeight.semibold,
                  ),
                  onPressed: () {},
                ),
              ),
            ),
            _row(
              'CNIcon',
              _pair(
                const CNIcon(
                  symbol: CNSymbol('heart', size: 28, weight: _thin),
                ),
                const CNIcon(
                  symbol: CNSymbol('heart', size: 28, weight: _thick),
                ),
              ),
            ),
            _row(
              'CNButton',
              _pair(
                CNButton(
                  label: 'Thin',
                  icon: const CNSymbol('star', size: 18, weight: _thin),
                  onPressed: () {},
                ),
                CNButton(
                  label: 'Black',
                  icon: const CNSymbol('star', size: 18, weight: _thick),
                  onPressed: () {},
                ),
              ),
            ),
            _row(
              'CNGlassButtonGroup',
              CNGlassButtonGroup(
                buttons: [
                  CNButtonData.icon(
                    icon: const CNSymbol('pencil', size: 20, weight: _thin),
                    onPressed: () {},
                  ),
                  CNButtonData.icon(
                    icon: const CNSymbol('pencil', size: 20, weight: _thick),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            _row(
              'CNPopupMenuButton\n($_picked)',
              CNPopupMenuButton.icon(
                buttonIcon: const CNSymbol(
                  'ellipsis.circle',
                  size: 22,
                  weight: _thick,
                ),
                items: const [
                  CNPopupMenuItem(
                    label: 'Thin item',
                    icon: CNSymbol('trash', weight: _thin),
                  ),
                  CNPopupMenuItem(
                    label: 'Black item',
                    icon: CNSymbol('trash', weight: _thick),
                  ),
                ],
                onSelected: (i) => setState(() => _picked = '$i'),
              ),
            ),
            _row(
              'CNSegmentedControl',
              CNSegmentedControl(
                labels: const ['', ''],
                sfSymbols: const [
                  CNSymbol('bolt', weight: _thin),
                  CNSymbol('bolt', weight: _thick),
                ],
                selectedIndex: _segment,
                onValueChanged: (i) => setState(() => _segment = i),
              ),
            ),
            _row(
              'CNSearchBar',
              const CNSearchBar(
                searchIcon: CNSymbol('magnifyingglass', weight: _thick),
              ),
            ),
            _row(
              'Native tab bar',
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _openTabBar,
                child: const Text('Open'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 100,
              child: CNTabBar(
                items: const [
                  CNTabBarItem(
                    label: 'Thin',
                    icon: CNSymbol('person', weight: _thin),
                  ),
                  CNTabBarItem(
                    label: 'Black',
                    icon: CNSymbol('person', weight: _thick),
                  ),
                ],
                currentIndex: _tab,
                onTap: (i) => setState(() => _tab = i),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
