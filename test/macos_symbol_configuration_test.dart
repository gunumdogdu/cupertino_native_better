// AppKit's `withSymbolConfiguration` replaces a symbol's configuration, where
// UIKit's `applyingSymbolConfiguration` adds to it. The macOS views set a size
// and then a colour, so up to 2.26.2 every coloured symbol lost its size and
// weight. They go through `NSImage.applyingSymbolConfiguration` and
// `ImageUtils.tinted` (ImageUtils.swift) instead; these tests read the Swift
// sources to keep it that way.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _macSources =
    'macos/cupertino_native_better/Sources/cupertino_native_better';

/// The lines of the macOS Swift sources outside ImageUtils.swift that match
/// [pattern], comments left out, as `file:line: text`.
List<String> _uses(RegExp pattern) => [
  for (final file
      in Directory(_macSources)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.swift'))
          .where((f) => !f.path.endsWith('/ImageUtils.swift')))
    for (final (i, line) in file.readAsLinesSync().indexed)
      if (!line.trimLeft().startsWith('//') && pattern.hasMatch(line))
        '${file.uri.pathSegments.last}:${i + 1}: ${line.trim()}',
];

void main() {
  test('macOS views add to a symbol configuration, never replace it', () {
    expect(_uses(RegExp(r'\.withSymbolConfiguration\(')), isEmpty);
    // The sources are where this test looks for them.
    expect(_uses(RegExp(r'\.applyingSymbolConfiguration\(')), isNotEmpty);
  });

  test('macOS views draw one plain colour with ImageUtils.tinted', () {
    // One palette colour also fills the cut-outs: the cross of
    // `xmark.circle.fill`.
    expect(_uses(RegExp(r'paletteColors: \[[^\],]+\]')), isEmpty);
    expect(_uses(RegExp(r'ImageUtils\.tinted\(')), isNotEmpty);
  });

  test('the shared helpers combine the configurations', () {
    final utils = File(
      '$_macSources/Utils/ImageUtils.swift',
    ).readAsStringSync();
    expect(
      RegExp(r'withSymbolConfiguration\(').allMatches(utils),
      hasLength(1),
    );
    expect(
      utils,
      contains(
        'withSymbolConfiguration(symbolConfiguration.applying(configuration))',
      ),
    );
    expect(utils, contains('.applying(.preferringMonochrome())'));
  });
}
