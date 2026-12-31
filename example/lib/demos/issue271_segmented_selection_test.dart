import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #271: a `CNSegmentedControl` lost its selection on iOS when its
/// `color` changed, e.g. on a switch between light and dark.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/271
///
/// Each pair shows a control that is updated in place, and under it one with
/// the same values that is created again for every step. **Works:** the two
/// look the same at every step, with "Two" or the moon selected. **Broken:**
/// the upper one has no selection, or keeps an earlier colour or icon size.
///
/// Tap *Next* to go through the steps: light, dark, light, another icon
/// style, and no colours at all. AUTO (probe `issue271`) does it by itself,
/// printing `CNB_SHOT 271-<step>`.
///
/// `ICONS=true` shows the icon colours of the buttons and `CNIcon` instead of
/// the segmented controls and the slider, and `MODES=true` every rendering
/// mode of a symbol on both buttons. `MENU=true` has a popup menu button
/// whose symbol changes: after "Play / pause" twice within five seconds, its
/// menu must still count selections.
///
/// With `SYSTEM=true` it is the reporter's example instead, which follows the
/// device: `xcrun simctl ui booted appearance dark`, then `light`.
class Issue271SegmentedSelectionTestPage extends StatelessWidget {
  /// Creates the page.
  const Issue271SegmentedSelectionTestPage({super.key, this.autoCycle = false});

  /// Goes through the steps by itself, printing `CNB_SHOT`.
  final bool autoCycle;

  static const _system = bool.fromEnvironment('SYSTEM');
  static const _modes = bool.fromEnvironment('MODES');
  static const _menu = bool.fromEnvironment('MENU');

  @override
  Widget build(BuildContext context) => _system
      ? const _Reporter()
      : _modes
      ? const _Modes()
      : _menu
      ? const _Menu()
      : _Steps(autoCycle: autoCycle);
}

class _Menu extends StatefulWidget {
  const _Menu();

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  bool _playing = false;
  int _selected = 0;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Text('Selected $_selected times'),
          const SizedBox(height: 20),
          CupertinoButton.filled(
            onPressed: () => setState(() => _playing = !_playing),
            child: const Text('Play / pause'),
          ),
          const SizedBox(height: 40),
          CNPopupMenuButton.icon(
            buttonIcon: CNSymbol(_playing ? 'pause.fill' : 'play.fill'),
            items: const [
              CNPopupMenuItem(label: 'One'),
              CNPopupMenuItem(label: 'Two'),
            ],
            onSelected: (_) => setState(() => _selected++),
          ),
        ],
      ),
    ),
  );
}

/// One symbol in every rendering mode (rows) on every kind of control
/// (columns). All of a row should have the same colours, except that a popup
/// menu button draws "no mode" as hierarchical.
class _Modes extends StatelessWidget {
  const _Modes();

  static const _purple = Color(0xFF7A00CC);

  static const _symbols = {
    'no colour': CNSymbol('cloud.sun.fill', size: 20),
    'no mode': CNSymbol('cloud.sun.fill', size: 20, color: _purple),
    'monochrome': CNSymbol(
      'cloud.sun.fill',
      size: 20,
      color: _purple,
      mode: CNSymbolRenderingMode.monochrome,
    ),
    'hierarchical': CNSymbol(
      'cloud.sun.fill',
      size: 20,
      color: _purple,
      mode: CNSymbolRenderingMode.hierarchical,
    ),
    'palette': CNSymbol(
      'cloud.sun.fill',
      size: 20,
      paletteColors: [Color(0xFF0A6B3A), Color(0xFFFF3B30)],
      mode: CNSymbolRenderingMode.palette,
    ),
    'multicolor': CNSymbol(
      'cloud.sun.fill',
      size: 20,
      mode: CNSymbolRenderingMode.multicolor,
    ),
  };

  static Widget _popup(CNSymbol symbol, CNButtonStyle style) =>
      CNPopupMenuButton.icon(
        buttonIcon: symbol,
        buttonStyle: style,
        items: const [CNPopupMenuItem(label: 'One')],
        onSelected: (_) {},
      );

  static Widget _button(CNSymbol symbol, CNButtonStyle style) => CNButton.icon(
    icon: symbol,
    config: CNButtonConfig(style: style),
    onPressed: () {},
  );

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: const Color(0xFFFFFFFF),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: DefaultTextStyle(
          style: const TextStyle(fontSize: 12, color: Color(0xFF000000)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CNButton glass, plain, filled; popup glass, plain, filled; '
                'CNIcon',
              ),
              for (final e in _symbols.entries) ...[
                const SizedBox(height: 10),
                Text(e.key),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final style in const [
                      CNButtonStyle.glass,
                      CNButtonStyle.plain,
                      CNButtonStyle.filled,
                    ])
                      _button(e.value, style),
                    for (final style in const [
                      CNButtonStyle.glass,
                      CNButtonStyle.plain,
                      CNButtonStyle.filled,
                    ])
                      _popup(e.value, style),
                    CNIcon(symbol: e.value),
                  ],
                ),
              ],
              const Spacer(),
              const Text('CNToolbar: the same six, in the order above'),
              CNToolbar(
                items: [
                  for (final e in _symbols.entries)
                    CNToolbarButton(
                      label: e.key,
                      icon: e.value,
                      onPressed: () {},
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Reporter extends StatelessWidget {
  const _Reporter();

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return CupertinoPageScaffold(
      child: Center(
        child: CNSegmentedControl(
          labels: const ['One', 'Two', 'Three'],
          selectedIndex: 1,
          onValueChanged: (_) {},
          color: dark ? const Color(0xFF3A6B0A) : const Color(0xFFDCF0C9),
        ),
      ),
    );
  }
}

/// The values of one step; null leaves a parameter out.
class _Style {
  const _Style(
    this.name, {
    this.dark = false,
    this.color,
    this.iconColor,
    this.iconSize,
    this.iconMode,
    this.thumb,
    this.track,
    this.popupTint,
  });

  final String name;
  final bool dark;
  final Color? color;
  final Color? iconColor;
  final double? iconSize;
  final CNSymbolRenderingMode? iconMode;
  final Color? thumb;
  final Color? track;
  final Color? popupTint;
}

const _light = _Style(
  'light',
  color: Color(0xFFDCF0C9),
  iconColor: Color(0xFF0A6B3A),
  iconSize: 14,
  thumb: Color(0xFFDCF0C9),
  track: Color(0xFFFFB3B3),
  popupTint: Color(0xFFB00020),
);

const _steps = [
  _light,
  _Style(
    'dark',
    dark: true,
    color: Color(0xFF3A6B0A),
    iconColor: Color(0xFFFFD60A),
    iconSize: 14,
    thumb: Color(0xFF3A6B0A),
    track: Color(0xFF802020),
    popupTint: Color(0xFFFFD60A),
  ),
  _light,
  _Style(
    'icons',
    color: Color(0xFFDCF0C9),
    iconColor: Color(0xFF7A00CC),
    iconSize: 20,
    iconMode: CNSymbolRenderingMode.hierarchical,
    thumb: Color(0xFFDCF0C9),
    track: Color(0xFFFFB3B3),
    popupTint: Color(0xFFB00020),
  ),
  _Style('none'),
  _light,
];

class _Steps extends StatefulWidget {
  const _Steps({required this.autoCycle});

  final bool autoCycle;

  @override
  State<_Steps> createState() => _StepsState();
}

class _StepsState extends State<_Steps> {
  int _step = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) unawaited(_run());
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    for (var i = 0; i < _steps.length; i++) {
      if (!mounted) return;
      setState(() => _step = i);
      await Future<void>.delayed(const Duration(milliseconds: 2000));
      debugPrint('CNB_SHOT 271-$i-${_steps[i].name}');
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    }
  }

  static const _icons = bool.fromEnvironment('ICONS');

  List<Widget> _iconPairs(_Style s) {
    final symbol = CNSymbol(
      'cloud.sun.fill',
      size: 20,
      color: s.iconColor,
      mode: s.iconMode,
    );
    return [
      _pair(
        'CNButton.icon: symbol colour and mode',
        CNButton.icon(icon: symbol, onPressed: () {}),
      ),
      _pair(
        'CNPopupMenuButton.icon: symbol colour and mode',
        CNPopupMenuButton.icon(
          buttonIcon: symbol,
          items: const [CNPopupMenuItem(label: 'One')],
          onSelected: (_) {},
        ),
      ),
      _pair(
        'The same, plain style',
        CNPopupMenuButton.icon(
          buttonIcon: symbol,
          buttonStyle: CNButtonStyle.plain,
          items: const [CNPopupMenuItem(label: 'One')],
          onSelected: (_) {},
        ),
      ),
      _pair('CNIcon: symbol colour and mode', CNIcon(symbol: symbol)),
      _pair(
        'Filled popup menu button: tint',
        CNPopupMenuButton(
          buttonLabel: 'Options',
          buttonStyle: CNButtonStyle.filled,
          tint: s.popupTint,
          items: const [CNPopupMenuItem(label: 'One')],
          onSelected: (_) {},
        ),
      ),
    ];
  }

  Widget _pair(String title, Widget control) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 6),
        SizedBox(height: 40, child: Center(child: control)),
        SizedBox(
          height: 40,
          child: Center(
            child: KeyedSubtree(key: ValueKey('$title$_step'), child: control),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = _steps[_step];
    return CupertinoTheme(
      data: CupertinoThemeData(
        brightness: s.dark ? Brightness.dark : Brightness.light,
      ),
      child: CupertinoPageScaffold(
        backgroundColor: s.dark
            ? const Color(0xFF000000)
            : const Color(0xFFFFFFFF),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: DefaultTextStyle(
              style: TextStyle(
                color: s.dark
                    ? const Color(0xFFFFFFFF)
                    : const Color(0xFF000000),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Step $_step: ${s.name}')),
                      CupertinoButton(
                        onPressed: () =>
                            setState(() => _step = (_step + 1) % _steps.length),
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                  if (_icons)
                    ..._iconPairs(s)
                  else ...[
                    _pair(
                      'Labels: color',
                      CNSegmentedControl(
                        labels: const ['One', 'Two', 'Three'],
                        selectedIndex: 1,
                        onValueChanged: (_) {},
                        color: s.color,
                      ),
                    ),
                    _pair(
                      'Symbols: color, iconColor, iconSize, iconRenderingMode',
                      CNSegmentedControl(
                        labels: const ['Sun', 'Moon', 'Cloud'],
                        sfSymbols: const [
                          CNSymbol('sun.max.fill'),
                          CNSymbol('moon.stars.fill'),
                          CNSymbol('cloud.sun.fill'),
                        ],
                        selectedIndex: 1,
                        onValueChanged: (_) {},
                        color: s.color,
                        iconColor: s.iconColor,
                        iconSize: s.iconSize,
                        iconRenderingMode: s.iconMode,
                      ),
                    ),
                    _pair(
                      'Slider: thumbColor, trackBackgroundColor',
                      CNSlider(
                        value: 0.4,
                        onChanged: (_) {},
                        thumbColor: s.thumb,
                        trackBackgroundColor: s.track,
                      ),
                    ),
                    _pair(
                      'Glass popup menu button: tint',
                      CNPopupMenuButton(
                        buttonLabel: 'Options',
                        buttonStyle: CNButtonStyle.glass,
                        tint: s.popupTint,
                        items: const [CNPopupMenuItem(label: 'One')],
                        onSelected: (_) {},
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
