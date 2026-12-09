// Issue #235: the same CNSymbol size drew a smaller glyph in a
// CNGlassButtonGroup button than in a CNButton (about 1.3x).
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue235
//
// Each row: a CNButton.icon on the left, a one-button CNGlassButtonGroup on
// the right, both 44 pt with the symbol at 17. The last rows check that
// titled group buttons and icon buttons with their own padding keep their
// sizes.

import 'package:cupertino_native_better/cupertino_native_better.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

class Issue235GlassGroupSymbolSizeTestPage extends StatelessWidget {
  const Issue235GlassGroupSymbolSizeTestPage({super.key});

  static const _symbols = ['heart', 'square.and.arrow.up', 'xmark', 'gear'];

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#235 group symbol size'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('CNButton.icon  |  CNGlassButtonGroup, size 17'),
            const SizedBox(height: 8),
            for (final name in _symbols)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: CNButton.icon(
                        icon: CNSymbol(name, size: 17),
                        onPressed: () {},
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: CNGlassButtonGroup(
                        spacing: 14,
                        spacingForGlass: 0,
                        buttons: [
                          CNButtonData.icon(
                            icon: CNSymbol(name, size: 17),
                            config: const CNButtonDataConfig(
                              width: 44,
                              minHeight: 44,
                            ),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            const Text('Group with titles and icons'),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: CNGlassButtonGroup(
                buttons: [
                  CNButtonData(label: 'Edit', onPressed: () {}),
                  CNButtonData.icon(
                    icon: const CNSymbol('trash', size: 17),
                    onPressed: () {},
                  ),
                  CNButtonData(label: 'Share', onPressed: () {}),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Icon buttons, default config'),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: CNGlassButtonGroup(
                buttons: [
                  for (final name in _symbols)
                    CNButtonData.icon(
                      icon: CNSymbol(name, size: 20),
                      onPressed: () {},
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
