import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// macOS: a symbol keeps its size, weight and shape when it gets a colour.
///
/// Every row shows one symbol at one size. The first column has no colour;
/// the others only add one, so all the symbols of a row should be equally
/// large and equally bold, and `xmark.circle.fill` should keep its cross
/// (hierarchical draws the circle lighter, multicolor in its own colours).
///
/// Up to 2.26.2 the coloured ones were drawn at 13 points, regular weight,
/// whatever size and weight they asked for, and the cross was filled.
class MacosSymbolSizeTestPage extends StatelessWidget {
  const MacosSymbolSizeTestPage({super.key});

  static const _red = Color(0xFFD00000);
  static const _blue = Color(0xFF0040D0);
  static const _size = 28.0;
  static const columns = [
    'no colour',
    'color',
    'monochrome',
    'hierarchical',
    'palette',
    'multicolor',
    'tint',
  ];

  static CNSymbol _symbol(
    String name,
    String kind, {
    double size = _size,
    CNSymbolWeight? weight,
  }) => switch (kind) {
    'color' => CNSymbol(name, size: size, weight: weight, color: _red),
    'monochrome' => CNSymbol(
      name,
      size: size,
      weight: weight,
      color: _red,
      mode: CNSymbolRenderingMode.monochrome,
    ),
    'hierarchical' => CNSymbol(
      name,
      size: size,
      weight: weight,
      color: _red,
      mode: CNSymbolRenderingMode.hierarchical,
    ),
    'palette' => CNSymbol(
      name,
      size: size,
      weight: weight,
      paletteColors: const [_red, _blue],
      mode: CNSymbolRenderingMode.palette,
    ),
    'multicolor' => CNSymbol(
      name,
      size: size,
      weight: weight,
      mode: CNSymbolRenderingMode.multicolor,
    ),
    _ => CNSymbol(name, size: size, weight: weight),
  };

  Widget _row(String title, Widget Function(String kind) cell) => SizedBox(
    height: 58,
    child: Row(
      children: [
        SizedBox(
          width: 170,
          child: Text(title, style: const TextStyle(fontSize: 12)),
        ),
        for (final kind in columns)
          SizedBox(width: 100, child: Center(child: cell(kind))),
      ],
    ),
  );

  Widget _button(
    String symbol,
    String kind,
    CNButtonStyle style, {
    CNSymbolWeight? weight,
  }) => CNButton.icon(
    icon: _symbol(symbol, kind, weight: weight),
    tint: kind == 'tint' ? _red : null,
    config: CNButtonConfig(style: style, minHeight: 50, width: 50),
    onPressed: () {},
  );

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 36, 12, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 20,
              child: Row(
                children: [
                  const SizedBox(width: 170),
                  for (final kind in columns)
                    SizedBox(
                      width: 100,
                      child: Text(
                        kind,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            for (final style in [
              CNButtonStyle.plain,
              CNButtonStyle.glass,
              CNButtonStyle.gray,
            ])
              for (final symbol in ['square.and.arrow.up', 'xmark.circle.fill'])
                _row(
                  '${style.name} $symbol',
                  (kind) => _button(symbol, kind, style),
                ),
            _row(
              'glass heart, heavy',
              (kind) => _button(
                'heart',
                kind,
                CNButtonStyle.glass,
                weight: CNSymbolWeight.heavy,
              ),
            ),
            _row(
              'popup menu button',
              (kind) => CNPopupMenuButton.icon(
                buttonIcon: _symbol('square.and.arrow.up', kind),
                tint: kind == 'tint' ? _red : null,
                size: 50,
                buttonStyle: CNButtonStyle.glass,
                items: const [CNPopupMenuItem(label: 'One')],
                onSelected: (_) {},
              ),
            ),
            _row(
              'CNIcon heart, heavy',
              (kind) => CNIcon(
                symbol: _symbol('heart', kind, weight: CNSymbolWeight.heavy),
              ),
            ),
            _row(
              'segments',
              (kind) => SizedBox(
                width: 92,
                child: CNSegmentedControl(
                  labels: const ['', ''],
                  sfSymbols: [
                    _symbol('heart', kind, size: 24),
                    _symbol('xmark.circle.fill', kind, size: 24),
                  ],
                  selectedIndex: 0,
                  onValueChanged: (_) {},
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
