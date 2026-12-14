import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;

/// #251 and #252: the size of a `customIcon`.
///
/// Issues: https://github.com/gunumdogdu/cupertino_native_better/issues/251
/// and https://github.com/gunumdogdu/cupertino_native_better/issues/252.
///
/// ### How this screen checks it
///
/// **#251**: each row puts a `CNGlassButtonGroup` with a custom plus and
/// settings next to a `CNButton.icon` with the same `customIconSize`.
/// **Works:** the group's icons grow with the size, as the button's does.
/// **Broken:** the group's icons stay 20 pt in every row.
///
/// **#252**: plus, close and settings at 18 pt, each in an 18 pt grey square,
/// drawn by `CNIcon` (`customIcon`), by Flutter's `Icon`, and as SF Symbols,
/// then as glass `CNButton.icon`s, `CNPopupMenuButton.icon`s and `CNTabBar`
/// items. Material draws plus and close smaller in
/// their em box than settings, and Flutter's `Icon` keeps that. With **Em
/// box** off (`CNIconFit.ink`, the default) every `CNIcon` glyph fills its
/// square, so plus and close come out about 1.6 times as wide as Flutter's.
/// **Works:** with **Em box** on (`CNIconFit.emBox`), the `CNIcon` row
/// matches the `Icon` row, and every other row switches too.
class Issue251CustomIconSizeTestPage extends StatefulWidget {
  const Issue251CustomIconSizeTestPage({super.key, this.initialEmBox = false});

  /// Starts with **Em box** on.
  final bool initialEmBox;

  @override
  State<Issue251CustomIconSizeTestPage> createState() =>
      _Issue251CustomIconSizeTestPageState();
}

class _Issue251CustomIconSizeTestPageState
    extends State<Issue251CustomIconSizeTestPage> {
  static const _sizes = <double>[12, 20, 30];
  static const _glyphs = <(IconData, String)>[
    (Icons.add, 'plus'),
    (Icons.close, 'xmark'),
    (Icons.settings, 'gearshape'),
  ];

  late bool _emBox = widget.initialEmBox;
  int _tab = 0;

  CNIconFit get _fit => _emBox ? CNIconFit.emBox : CNIconFit.ink;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.white,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#251 #252: custom icon size'),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(child: _list()),
            CNTabBar(
              items: [
                for (final g in _glyphs)
                  CNTabBarItem(
                    label: g.$2,
                    customIcon: g.$1,
                    customIconFit: _fit,
                  ),
              ],
              currentIndex: _tab,
              onTap: (i) => setState(() => _tab = i),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Em box')),
            CupertinoSwitch(
              value: _emBox,
              onChanged: (v) => setState(() => _emBox = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('#251: group vs button, customIconSize'),
        const SizedBox(height: 8),
        for (final s in _sizes) _groupRow(s),
        const SizedBox(height: 12),
        const Text('#252: 18 pt, grey square = 18 pt'),
        const SizedBox(height: 8),
        _glyphRow(
          'CNIcon',
          (g) => CNIcon(
            customIcon: g.$1,
            customIconFit: _fit,
            size: 18,
            color: CupertinoColors.black,
          ),
        ),
        _glyphRow(
          'Icon',
          (g) => Icon(g.$1, size: 18, color: CupertinoColors.black),
        ),
        _glyphRow(
          'SF',
          (g) => CNIcon(
            symbol: CNSymbol(g.$2, size: 18),
            size: 18,
            color: CupertinoColors.black,
          ),
        ),
        Row(
          children: [
            const SizedBox(width: 64, child: Text('Button')),
            for (final g in _glyphs) ...[
              CNButton.icon(
                customIcon: g.$1,
                onPressed: () {},
                config: CNButtonConfig(
                  style: CNButtonStyle.glass,
                  customIconSize: 18,
                  customIconFit: _fit,
                ),
              ),
              const SizedBox(width: 14),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const SizedBox(width: 64, child: Text('Menu')),
            for (final g in _glyphs) ...[
              CNPopupMenuButton.icon(
                buttonCustomIcon: g.$1,
                buttonCustomIconFit: _fit,
                buttonCustomIconColor: CupertinoColors.black,
                items: [
                  CNPopupMenuItem(
                    label: g.$2,
                    customIcon: g.$1,
                    customIconFit: _fit,
                  ),
                ],
                onSelected: (_) {},
              ),
              const SizedBox(width: 14),
            ],
          ],
        ),
      ],
    );
  }

  Widget _groupRow(double s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text('${s.toInt()}')),
          SizedBox(
            width: 120,
            height: 56,
            child: CNGlassButtonGroup(
              buttons: [
                CNButtonData.icon(
                  customIcon: Icons.add,
                  onPressed: () {},
                  config: CNButtonDataConfig(
                    customIconSize: s,
                    customIconFit: _fit,
                  ),
                ),
                CNButtonData.icon(
                  customIcon: Icons.settings,
                  onPressed: () {},
                  config: CNButtonDataConfig(
                    customIconSize: s,
                    customIconFit: _fit,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          CNButton.icon(
            customIcon: Icons.add,
            onPressed: () {},
            config: CNButtonConfig(
              style: CNButtonStyle.glass,
              customIconSize: s,
              customIconFit: _fit,
            ),
          ),
        ],
      ),
    );
  }

  Widget _glyphRow(String label, Widget Function((IconData, String)) build) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          SizedBox(width: 64, child: Text(label)),
          for (final g in _glyphs) ...[
            Container(
              width: 18,
              height: 18,
              color: const Color(0xFFE0E0E0),
              alignment: Alignment.center,
              child: build(g),
            ),
            const SizedBox(width: 40),
          ],
        ],
      ),
    );
  }
}
