// #271: a colour change made the native segmented control lose its
// selection. What Dart sends when a colour, mode or tint changes or is taken
// away, checked on every control that updates its symbols in place.

import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The native path only exists in a test running on a Mac.
final bool _notOnMac = !Platform.isMacOS;

const _green = Color(0xFF0A6B3A);
const _purple = Color(0xFF7A00CC);
const _items = [CNPopupMenuItem(label: 'One')];

void main() {
  /// Every call to a native view of [type], as (view id, call).
  List<(int, MethodCall)> mockNative(WidgetTester tester, String type) {
    final calls = <(int, MethodCall)>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (_) async => null,
    );
    for (var id = 0; id < 100; id++) {
      messenger.setMockMethodCallHandler(MethodChannel('${type}_$id'), (
        call,
      ) async {
        calls.add((id, call));
        return call.method.contains('ntrinsicSize')
            ? {'width': 44.0, 'height': 44.0}
            : null;
      });
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 100; id++) {
        messenger.setMockMethodCallHandler(MethodChannel('${type}_$id'), null);
      }
    });
    return calls;
  }

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: CupertinoThemeData(brightness: brightness),
        home: Center(child: child),
      ),
    );
    // Lets PlatformViewGuard's debug delay and the awaited sends pass.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  void onBoth(
    String name,
    Future<void> Function(WidgetTester tester, TargetPlatform platform) body,
  ) {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
      testWidgets('${platform.name}: $name', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        await body(tester, platform);
        await tester.pumpWidget(const SizedBox());
        // Kept popup buttons are let go.
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 10));
        debugDefaultTargetPlatformOverride = null;
      }, skip: _notOnMac);
    }
  }

  List<Map<Object?, Object?>> argsOf(
    List<(int, MethodCall)> calls,
    String method,
  ) => [
    for (final (_, call) in calls)
      if (call.method == method) call.arguments as Map<Object?, Object?>,
  ];

  group('CNSegmentedControl', () {
    Widget control({
      Color? color,
      Color? iconColor,
      double? iconSize,
      CNSymbolRenderingMode? mode,
    }) => CNSegmentedControl(
      labels: const [],
      sfSymbols: const [CNSymbol('sun.max'), CNSymbol('moon')],
      selectedIndex: 1,
      onValueChanged: (_) {},
      color: color,
      iconColor: iconColor,
      iconSize: iconSize,
      iconRenderingMode: mode,
    );

    onBoth('sends only the style that changed, null when removed', (
      tester,
      _,
    ) async {
      final calls = mockNative(tester, 'CupertinoNativeSegmentedControl');
      await show(tester, control(color: _green, iconColor: _green));
      calls.clear();

      await show(tester, control(color: _purple, iconColor: _green));
      expect(argsOf(calls, 'setStyle'), [
        {'tint': _purple.toARGB32()},
      ]);
      calls.clear();

      await show(
        tester,
        control(
          color: _purple,
          iconColor: _purple,
          mode: CNSymbolRenderingMode.hierarchical,
        ),
      );
      expect(argsOf(calls, 'setStyle'), hasLength(1));
      expect(argsOf(calls, 'setStyle').single, isNot(contains('tint')));
      expect(
        argsOf(calls, 'setStyle').single,
        allOf(
          containsPair('iconColor', _purple.toARGB32()),
          containsPair('iconRenderingMode', 'hierarchical'),
        ),
      );
      calls.clear();

      await show(tester, control());
      expect(
        argsOf(calls, 'setStyle').single,
        allOf(
          containsPair('tint', null),
          containsPair('iconColor', null),
          containsPair('iconRenderingMode', null),
        ),
      );
      calls.clear();

      await show(tester, control());
      expect(argsOf(calls, 'setStyle'), isEmpty);
    });

    onBoth('iconSize overrides the size of the symbols', (tester, _) async {
      final calls = mockNative(tester, 'CupertinoNativeSegmentedControl');
      await show(tester, control(iconSize: 14));
      final params =
          (tester.widget(
                        find.byWidgetPredicate(
                          (w) => w is UiKitView || w is AppKitView,
                        ),
                      )
                      as dynamic)
                  .creationParams
              as Map;
      expect(params['sfSymbolSizes'], [14.0, 14.0]);
      calls.clear();

      await show(tester, control(iconSize: 30));
      expect(
        calls
            .map((c) => c.$2.arguments)
            .whereType<Map<Object?, Object?>>()
            .map((a) => a['sfSymbolSizes'])
            .nonNulls,
        [
          [30.0, 30.0],
        ],
      );
    });
  });

  onBoth('CNSlider sends a removed thumb and track colour as null', (
    tester,
    _,
  ) async {
    final calls = mockNative(tester, 'CupertinoNativeSlider');
    Widget slider(Color? color) => CNSlider(
      value: 0.5,
      onChanged: (_) {},
      thumbColor: color,
      trackBackgroundColor: color,
    );
    await show(tester, slider(_green));
    calls.clear();

    await show(tester, slider(null));
    final style = {for (final a in argsOf(calls, 'setStyle')) ...a};
    expect(style, containsPair('thumbTint', null));
    expect(style, containsPair('trackBackgroundTint', null));
  });

  const colored = CNSymbol(
    'sun.max',
    color: _purple,
    mode: CNSymbolRenderingMode.hierarchical,
  );

  onBoth('CNButton.icon sends a removed colour and mode as null, once', (
    tester,
    _,
  ) async {
    final calls = mockNative(tester, 'CupertinoNativeButton');
    Widget button(CNSymbol icon) => CNButton.icon(icon: icon, onPressed: () {});
    await show(tester, button(colored));
    calls.clear();

    await show(tester, button(const CNSymbol('sun.max')));
    expect(
      argsOf(calls, 'setButtonIcon').single,
      allOf(
        containsPair('buttonIconName', 'sun.max'),
        containsPair('buttonIconColor', null),
        containsPair('buttonIconRenderingMode', null),
      ),
    );
    calls.clear();

    // Only the mode.
    await show(
      tester,
      button(const CNSymbol('sun.max', mode: CNSymbolRenderingMode.multicolor)),
    );
    expect(
      argsOf(calls, 'setButtonIcon').single,
      containsPair('buttonIconRenderingMode', 'multicolor'),
    );
  });

  onBoth('CNButton with an image asset sends it once', (tester, _) async {
    final calls = mockNative(tester, 'CupertinoNativeButton');
    Widget button(Color? color) => CNButton.icon(
      imageAsset: CNImageAsset('assets/a.png', size: 18, color: color),
      onPressed: () {},
    );
    await show(tester, button(_green));
    calls.clear();
    await show(tester, button(_green));
    expect(argsOf(calls, 'setButtonIcon'), isEmpty);

    await show(tester, button(null));
    expect(
      argsOf(calls, 'setButtonIcon').single,
      allOf(
        containsPair('buttonIconColor', null),
        containsPair('buttonIconSize', 18.0),
      ),
    );
  });

  onBoth('CNIcon sends removed values as null', (tester, _) async {
    final calls = mockNative(tester, 'CupertinoNativeIcon');
    await show(
      tester,
      const CNIcon(
        symbol: CNSymbol(
          'sun.max',
          color: _purple,
          paletteColors: [_purple, _green],
          mode: CNSymbolRenderingMode.palette,
        ),
      ),
    );
    calls.clear();

    await show(
      tester,
      const CNIcon(
        symbol: CNSymbol('sun.max', mode: CNSymbolRenderingMode.multicolor),
      ),
    );
    expect(
      argsOf(calls, 'setStyle').single,
      allOf(
        containsPair('iconColor', null),
        containsPair('iconPaletteColors', null),
        containsPair('iconRenderingMode', 'multicolor'),
      ),
    );
  });

  group('CNPopupMenuButton', () {
    Widget button(CNSymbol icon, {Color? tint}) => CNPopupMenuButton.icon(
      buttonIcon: icon,
      tint: tint,
      items: _items,
      onSelected: (_) {},
    );

    onBoth('sends a changed or removed colour and mode, once', (
      tester,
      _,
    ) async {
      final calls = mockNative(tester, 'CupertinoNativePopupMenuButton');
      await show(tester, button(const CNSymbol('sun.max', color: _green)));
      calls.clear();

      await show(tester, button(colored));
      expect(
        argsOf(calls, 'setButtonIcon').single,
        allOf(
          containsPair('buttonIconColor', _purple.toARGB32()),
          containsPair('buttonIconRenderingMode', 'hierarchical'),
        ),
      );
      calls.clear();

      await show(tester, button(colored));
      expect(argsOf(calls, 'setButtonIcon'), isEmpty);

      await show(tester, button(const CNSymbol('sun.max')));
      expect(
        argsOf(calls, 'setButtonIcon').single,
        allOf(
          containsPair('buttonIconColor', null),
          containsPair('buttonIconRenderingMode', null),
        ),
      );
    });

    onBoth('a button shown again keeps working', (tester, _) async {
      final calls = mockNative(tester, 'CupertinoNativePopupMenuButton');
      final selected = <int>[];
      Widget icon(String name, Color color) => CNPopupMenuButton.icon(
        buttonIcon: CNSymbol(name, color: color),
        items: _items,
        onSelected: selected.add,
      );
      Future<void> select(int id) =>
          tester.binding.defaultBinaryMessenger.handlePlatformMessage(
            'CupertinoNativePopupMenuButton_$id',
            const StandardMethodCodec().encodeMethodCall(
              const MethodCall('itemSelected', {'index': 0}),
            ),
            (_) {},
          );

      // Another symbol is another native button; the first one is kept and
      // shown again.
      await show(tester, icon('play', _green));
      final play = calls.last.$1;
      await show(tester, icon('pause', _green));
      final pause = calls.last.$1;
      expect(pause, isNot(play));
      await show(tester, icon('play', _green));
      expect(calls.last.$1, play);

      await select(play);
      expect(selected, [0]);

      calls.clear();
      await show(tester, icon('play', _purple));
      expect(calls.map((c) => c.$1).toSet(), {play});
      expect(
        argsOf(calls, 'setButtonIcon').single,
        containsPair('buttonIconColor', _purple.toARGB32()),
      );

      // The second one is brought up to date from what it last showed.
      calls.clear();
      await show(tester, icon('pause', _purple));
      expect(calls.map((c) => c.$1).toSet(), {pause});
      expect(
        argsOf(calls, 'setButtonIcon').single,
        allOf(
          containsPair('buttonIconName', 'pause'),
          containsPair('buttonIconColor', _purple.toARGB32()),
        ),
      );
      await select(pause);
      expect(selected, [0, 0]);
    });

    onBoth('a button about to be replaced is not turned dark', (
      tester,
      _,
    ) async {
      final calls = mockNative(tester, 'CupertinoNativePopupMenuButton');
      Widget filled(Color tint) => CNPopupMenuButton(
        buttonLabel: 'Options',
        buttonStyle: CNButtonStyle.filled,
        tint: tint,
        items: _items,
        onSelected: (_) {},
      );
      await show(tester, filled(_green));
      final light = calls.first.$1;
      calls.clear();

      await show(tester, filled(_purple), brightness: Brightness.dark);
      expect(
        calls
            .where((c) => c.$1 == light)
            .map((c) => c.$2.method)
            .where((m) => m == 'setBrightness' || m == 'setStyle'),
        isEmpty,
      );
    });
  });
}
