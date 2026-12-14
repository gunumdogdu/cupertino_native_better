import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/icon_renderer.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Material icon font of the SDK that runs the test, or null when it
/// isn't where the SDK keeps it (`flutter_tester` is in
/// `bin/cache/artifacts/engine/<platform>/`).
File? _materialIconsFont() {
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  final font = File(
    '${artifacts.path}/material_fonts/MaterialIcons-Regular.otf',
  );
  return font.existsSync() ? font : null;
}

/// The bounds of the opaque pixels of a PNG, in pixels, and its width.
Future<({Rect ink, int width})> _inkOf(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  return _inkOfImage((await codec.getNextFrame()).image);
}

/// [icon] drawn as Flutter's `Icon` lays it out: a line `size` tall with
/// the font's body centered in it, centered in a `size × size` square;
/// the square [pixels] wide.
Future<({Rect ink, int width})> _iconLayout(
  IconData icon,
  double size,
  int pixels,
) async {
  final painter = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        inherit: false,
        color: const Color(0xFF000000),
        fontSize: size,
        fontFamily: icon.fontFamily,
        height: 1.0,
        leadingDistribution: TextLeadingDistribution.even,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixels / size);
  painter.paint(
    canvas,
    Offset((size - painter.width) / 2, (size - painter.height) / 2),
  );
  return _inkOfImage(await recorder.endRecording().toImage(pixels, pixels));
}

Future<({Rect ink, int width})> _inkOfImage(ui.Image image) async {
  final data = (await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!.buffer.asUint8List();
  var minX = image.width, minY = image.height, maxX = -1, maxY = -1;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (data[(y * image.width + x) * 4 + 3] > 127) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  final width = image.width;
  image.dispose();
  return (
    ink: Rect.fromLTRB(
      minX.toDouble(),
      minY.toDouble(),
      maxX + 1.0,
      maxY + 1.0,
    ),
    width: width,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('#252 CNIconFit', () {
    setUp(clearIconImageCache);

    test('the fit is part of the render cache key', () {
      const icon = IconData(0x41, fontFamily: 'Roboto');
      final ink = iconDataToImageBytes(icon, size: 20);
      final emBox = iconDataToImageBytes(icon, size: 20, fit: CNIconFit.emBox);
      expect(identical(ink, emBox), isFalse);
      expect(
        identical(iconDataToImageBytes(icon, size: 20), ink),
        isTrue,
        reason: 'CNIconFit.ink is the default',
      );
    });

    final font = _materialIconsFont();
    testWidgets(
      'ink fills the square; emBox keeps the em box, as Icon draws it',
      (tester) async {
        await tester.runAsync(() async {
          final loader = FontLoader('MaterialIcons')
            ..addFont(
              Future.value(ByteData.sublistView(font!.readAsBytesSync())),
            );
          await loader.load();

          Future<({Rect ink, int width})> render(
            IconData icon,
            CNIconFit fit,
          ) async =>
              _inkOf((await iconDataToImageBytes(icon, size: 24, fit: fit))!);

          for (final icon in [Icons.add, Icons.close, Icons.settings]) {
            final ink = await render(icon, CNIconFit.ink);
            final emBox = await render(icon, CNIconFit.emBox);
            // Both fits give a `size × size` square.
            expect(emBox.width, ink.width);
            final px = ink.width / 24; // pixels per point

            // Ink: the glyph fills the square, whatever its font gives it.
            expect(
              ink.ink.longestSide,
              closeTo(24 * px, px),
              reason: '$icon ink',
            );

            // Em box: the glyph where Icon draws it, within a pixel.
            final icon24 = await _iconLayout(icon, 24, ink.width);
            for (final (a, b) in [
              (emBox.ink.left, icon24.ink.left),
              (emBox.ink.top, icon24.ink.top),
              (emBox.ink.right, icon24.ink.right),
              (emBox.ink.bottom, icon24.ink.bottom),
            ]) {
              expect(a, closeTo(b, 1.0), reason: '$icon em box');
            }
          }

          // Material's `add` is 14 of 24 units wide: in the em box it keeps
          // that, where ink makes it as wide as `settings`.
          final addEm = await render(Icons.add, CNIconFit.emBox);
          final px = addEm.width / 24;
          expect(addEm.ink.width, closeTo(14 * px, px));
          expect(addEm.ink.left, closeTo(5 * px, px));
        });
      },
      skip: font == null,
    );
  });

  group('#251 CNGlassButtonGroup customIconSize', () {
    testWidgets('the Flutter fallback passes customIconSize and the fit on', (
      tester,
    ) async {
      PlatformVersion.debugForceFallbacks = true;
      addTearDown(() => PlatformVersion.debugForceFallbacks = false);
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: CNGlassButtonGroup(
              buttons: [
                CNButtonData.icon(
                  customIcon: Icons.add,
                  onPressed: () {},
                  config: const CNButtonDataConfig(
                    customIconSize: 18,
                    customIconFit: CNIconFit.emBox,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final button = tester.widget<CNButton>(find.byType(CNButton));
      expect(button.config.customIconSize, 18);
      expect(button.config.customIconFit, CNIconFit.emBox);
      final icon = tester.widget<Icon>(find.byIcon(Icons.add));
      expect(icon.size, 18);
    });

    late List<MethodCall> calls;

    Future<void> settle(WidgetTester tester) async {
      // The custom icon renders to PNG with real async work.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Map<Object?, Object?> sentButton(int index) {
      final create = calls.firstWhere((c) => c.method == 'create');
      final bytes = (create.arguments as Map)['params'] as Uint8List;
      final params =
          const StandardMessageCodec().decodeMessage(
                ByteData.sublistView(bytes),
              )
              as Map<Object?, Object?>;
      return (params['buttons'] as List<Object?>)[index]
          as Map<Object?, Object?>;
    }

    // macOS first, as in glass_button_group_native_test.dart.
    for (final platform in [TargetPlatform.macOS, TargetPlatform.iOS]) {
      testWidgets('${platform.name}: the native group draws a custom icon at '
          'customIconSize and sends it as iconSize', (tester) async {
        calls = <MethodCall>[];
        // A render cached by the previous test belongs to that test's
        // fake-async zone, and doesn't call back in this one.
        clearIconImageCache();
        debugDefaultTargetPlatformOverride = platform;
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
          call,
        ) async {
          if (call.method == 'create') calls.add(call);
          return null;
        });
        for (var id = 0; id < 20; id++) {
          messenger.setMockMethodCallHandler(
            MethodChannel('CupertinoNativeGlassButtonGroup_$id'),
            (call) async {
              calls.add(call);
              return null;
            },
          );
        }
        addTearDown(() {
          messenger.setMockMethodCallHandler(
            SystemChannels.platform_views,
            null,
          );
          for (var id = 0; id < 20; id++) {
            messenger.setMockMethodCallHandler(
              MethodChannel('CupertinoNativeGlassButtonGroup_$id'),
              null,
            );
          }
        });

        final size = ValueNotifier<double>(18);
        final fit = ValueNotifier<CNIconFit>(CNIconFit.ink);
        await tester.pumpWidget(
          CupertinoApp(
            home: Center(
              child: ListenableBuilder(
                listenable: Listenable.merge([size, fit]),
                builder: (_, _) => CNGlassButtonGroup(
                  buttons: [
                    CNButtonData.icon(
                      customIcon: Icons.add,
                      onPressed: () {},
                      config: CNButtonDataConfig(
                        customIconSize: size.value,
                        customIconFit: fit.value,
                      ),
                    ),
                    CNButtonData.icon(
                      icon: const CNSymbol('tray', size: 22),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await settle(tester);

        expect(sentButton(0)['iconSize'], 18);
        expect(sentButton(0)['iconBytes'], isNotNull);
        expect(sentButton(1)['iconSize'], 22, reason: 'symbols keep theirs');

        // A new size, and then a new fit, re-render that button.
        for (final change in <VoidCallback>[
          () => size.value = 30,
          () => fit.value = CNIconFit.emBox,
        ]) {
          final from = calls.length;
          change();
          await tester.pump();
          await settle(tester);
          final updates = calls
              .skip(from)
              .where((c) => c.method == 'updateButton')
              .toList();
          expect(updates, hasLength(1));
          final args = updates.single.arguments as Map;
          expect(args['index'], 0);
          expect((args['button'] as Map)['iconSize'], 30);
          expect((args['button'] as Map)['iconBytes'], isNotNull);
        }

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        debugDefaultTargetPlatformOverride = null;
      }, skip: !PlatformVersion.shouldUseNativeGlass);
    }
  });

  group('CNButton', () {
    testWidgets(
      'a new customIconSize or fit renders the custom icon again',
      (tester) async {
        clearIconImageCache();
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final calls = <MethodCall>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          (call) async => null,
        );
        for (var id = 0; id < 40; id++) {
          messenger.setMockMethodCallHandler(
            MethodChannel('CupertinoNativeButton_$id'),
            (call) async {
              calls.add(call);
              return null;
            },
          );
        }
        addTearDown(() {
          messenger.setMockMethodCallHandler(
            SystemChannels.platform_views,
            null,
          );
          for (var id = 0; id < 40; id++) {
            messenger.setMockMethodCallHandler(
              MethodChannel('CupertinoNativeButton_$id'),
              null,
            );
          }
        });

        Future<void> settle() async {
          for (var i = 0; i < 10; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
        }

        final size = ValueNotifier<double>(18);
        final fit = ValueNotifier<CNIconFit>(CNIconFit.ink);
        await tester.pumpWidget(
          CupertinoApp(
            home: Center(
              child: ListenableBuilder(
                listenable: Listenable.merge([size, fit]),
                builder: (_, _) => CNButton.icon(
                  customIcon: Icons.add,
                  onPressed: () {},
                  config: CNButtonConfig(
                    customIconSize: size.value,
                    customIconFit: fit.value,
                  ),
                ),
              ),
            ),
          ),
        );
        await settle();

        for (final (change, expected) in <(VoidCallback, double)>[
          (() => size.value = 30, 30),
          (() => fit.value = CNIconFit.emBox, 30),
        ]) {
          final from = calls.length;
          change();
          await tester.pump();
          await settle();
          final icons = calls
              .skip(from)
              .where((c) => c.method == 'setButtonIcon')
              .toList();
          expect(icons, hasLength(1));
          final args = icons.single.arguments as Map;
          expect(args['buttonIconSize'], expected);
          expect(args['buttonCustomIconBytes'], isNotNull);
        }

        // An unchanged icon sends nothing.
        final from = calls.length;
        size.value = 30;
        fit.value = CNIconFit.emBox;
        await tester.pump();
        await settle();
        expect(
          calls.skip(from).where((c) => c.method == 'setButtonIcon'),
          isEmpty,
        );

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        debugDefaultTargetPlatformOverride = null;
      },
      skip: !PlatformVersion.shouldUseNativeGlass,
    );
  });
}
