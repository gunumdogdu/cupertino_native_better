import 'dart:async';
import 'dart:io' show File, Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// PR #261: on iOS 26 a tab bar should appear on its selected item, with no
/// Liquid Glass selection sliding in from the first item, both at launch and
/// when the bar is created again.
///
/// Settings come from `pr261.env` next to the app's executable (`KEY=VALUE`
/// lines, written into the installed simulator bundle, so a script can change
/// them between cold launches without a rebuild) or from a dart-define of the
/// same name:
/// - START: the selected item, default 2.
/// - TITLES: `on` gives every item a title, default off (icons only).
/// - SPLIT: `on` pins the last item to the right, default off.
/// - RECREATE: `on` creates the bar again 2.5 s after launch, default off.
/// - RICH: `on` adds a badge, a 12 pt label font and a bold selected label;
///   `badge` or `font` adds only one of them, `family` sets the labels in
///   Chalkduster.
/// - WIDTH: the bar's width in points, centred; default the full width.
/// - RUN: a launch number; a square in the top right corner takes one of six
///   colours from it, so a recording can tell this launch's frames from the
///   snapshot iOS shows of the previous one.
class Pr261TabBarLaunchTestPage extends StatefulWidget {
  const Pr261TabBarLaunchTestPage({super.key});

  @override
  State<Pr261TabBarLaunchTestPage> createState() =>
      _Pr261TabBarLaunchTestPageState();
}

final Map<String, String> _fileSettings = () {
  try {
    final file = File(
      '${File(Platform.resolvedExecutable).parent.path}/pr261.env',
    );
    if (!file.existsSync()) return const <String, String>{};
    return {
      for (final line in file.readAsLinesSync())
        if (line.contains('='))
          line.substring(0, line.indexOf('=')).trim(): line
              .substring(line.indexOf('=') + 1)
              .trim(),
    };
  } catch (_) {
    return const <String, String>{};
  }
}();

String _setting(String name, String fallback) {
  final fromFile = _fileSettings[name];
  if (fromFile != null && fromFile.isNotEmpty) return fromFile;
  final fromDefine = switch (name) {
    'START' => const String.fromEnvironment('START'),
    'TITLES' => const String.fromEnvironment('TITLES'),
    'SPLIT' => const String.fromEnvironment('SPLIT'),
    'RECREATE' => const String.fromEnvironment('RECREATE'),
    'RICH' => const String.fromEnvironment('RICH'),
    'RUN' => const String.fromEnvironment('RUN'),
    'WIDTH' => const String.fromEnvironment('WIDTH'),
    _ => '',
  };
  return fromDefine.isNotEmpty ? fromDefine : fallback;
}

class _Pr261TabBarLaunchTestPageState extends State<Pr261TabBarLaunchTestPage> {
  late int _index = int.tryParse(_setting('START', '2')) ?? 2;
  final bool _titles = _setting('TITLES', 'off') == 'on';
  final bool _split = _setting('SPLIT', 'off') == 'on';
  final bool _recreate = _setting('RECREATE', 'off') == 'on';
  late final String _richSetting = _setting('RICH', 'off');
  late final bool _badge = _richSetting == 'on' || _richSetting == 'badge';
  late final bool _font = _richSetting == 'on' || _richSetting == 'font';
  late final bool _family = _richSetting == 'family';
  final int _run = int.tryParse(_setting('RUN', '0')) ?? 0;
  final double? _width = double.tryParse(_setting('WIDTH', ''));
  int _generation = 0;

  static const _runColors = [
    Color(0xFFFF0000),
    Color(0xFF00C000),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFF00C0C0),
    Color(0xFFFF8000),
  ];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (_recreate) {
      _timer = Timer(const Duration(milliseconds: 2500), _rebuildBar);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _rebuildBar() {
    if (!mounted) return;
    setState(() => _generation++);
  }

  CNTabBarItem _item(String title, String symbol, {String? badge}) =>
      CNTabBarItem(
        label: _titles ? title : null,
        icon: CNSymbol(symbol),
        badge: _badge ? badge : null,
      );

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PR #261 tab bar on launch',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'selected $_index, titles ${_titles ? 'on' : 'off'}, '
                    'split ${_split ? 'on' : 'off'}, bar #$_generation',
                  ),
                  Text(
                    'settings file: ${_fileSettings.isEmpty ? 'none' : _fileSettings}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  CupertinoButton.filled(
                    onPressed: _rebuildBar,
                    child: const Text('Create the bar again'),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 120,
            right: 16,
            child: SizedBox.square(
              dimension: 40,
              child: ColoredBox(color: _runColors[_run % _runColors.length]),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: SizedBox(width: _width ?? double.infinity, child: _bar()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar() => CNTabBar(
    key: ValueKey(_generation),
    items: [
      _item('Home', 'house.fill'),
      _item('Search', 'magnifyingglass', badge: '3'),
      _item('Library', 'books.vertical.fill'),
      _item('Settings', 'gearshape.fill'),
    ],
    currentIndex: _index,
    split: _split,
    rightCount: 1,
    labelFontFamily: _family ? 'Chalkduster' : null,
    labelFontSize: _font || _family ? 12 : null,
    selectedLabelFontWeight: _font ? FontWeight.w700 : null,
    onTap: (i) => setState(() => _index = i),
  );
}
