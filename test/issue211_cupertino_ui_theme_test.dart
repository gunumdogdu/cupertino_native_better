// #211: an app built on package:cupertino_ui (Flutter 3.47+) sets its theme
// and localizations through cupertino_ui's own copies of the types, which
// Flutter's library doesn't see. The widgets read the nearest theme from
// either library, and their fallbacks get localizations.

import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/cupertino_ui_bridge.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _red = Color(0xFFFF0000);
const _green = Color(0xFF00FF00);

/// Below Flutter 3.44 pub picks cupertino_ui 0.0.1, which re-exports
/// Flutter's library: there is one copy and nothing to tell apart.
final bool _oneCopy = ui.CupertinoTheme == CupertinoTheme;

/// The native views only exist in a test running on a Mac.
final bool _notOnMac = !Platform.isMacOS;

void main() {
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    PlatformVersion.reset();
  });

  /// What the widgets read from the theme at the [Builder] in [app].
  Future<
    ({Brightness brightness, Color primary, bool? themeIsDark, Color label})
  >
  read(WidgetTester tester, Widget Function(Widget probe) app) async {
    late ({
      Brightness brightness,
      Color primary,
      bool? themeIsDark,
      Color label,
    })
    out;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) {
            out = (
              brightness: ThemeHelper.getBrightness(context),
              primary: ThemeHelper.getPrimaryColor(context),
              themeIsDark: ThemeHelper.themeIsDark(context),
              label: CupertinoColors.label.resolveFor(context),
            );
            return const SizedBox();
          },
        ),
      ),
    );
    return out;
  }

  group('the theme', () {
    testWidgets('of an app built on cupertino_ui', (tester) async {
      final got = await read(
        tester,
        (probe) => ui.CupertinoApp(
          theme: const ui.CupertinoThemeData(
            brightness: Brightness.dark,
            primaryColor: _red,
          ),
          home: probe,
        ),
      );
      expect(got.brightness, Brightness.dark);
      expect(got.primary, _red);
      expect(got.themeIsDark, isTrue);
      expect(got.label, CupertinoColors.label.darkColor);
    }, skip: _oneCopy);

    testWidgets('of an app built on Flutter\'s library, as before', (
      tester,
    ) async {
      final got = await read(
        tester,
        (probe) => CupertinoApp(
          theme: const CupertinoThemeData(
            brightness: Brightness.dark,
            primaryColor: _red,
          ),
          home: probe,
        ),
      );
      expect(got.brightness, Brightness.dark);
      expect(got.primary, _red);
      expect(got.themeIsDark, isTrue);
      expect(got.label.toARGB32(), CupertinoColors.label.darkColor.toARGB32());
    });

    testWidgets('that follows the system gives no brightness of its own', (
      tester,
    ) async {
      final got = await read(tester, (probe) => ui.CupertinoApp(home: probe));
      expect(got.themeIsDark, isNull);
      expect(got.brightness, Brightness.light);
      expect(got.label, CupertinoColors.label.color);
    }, skip: _oneCopy);

    testWidgets('nearest to the widget wins, from either library', (
      tester,
    ) async {
      final sdkBelowUi = await read(
        tester,
        (probe) => ui.CupertinoApp(
          theme: const ui.CupertinoThemeData(
            brightness: Brightness.dark,
            primaryColor: _red,
          ),
          home: CupertinoTheme(
            data: const CupertinoThemeData(
              brightness: Brightness.light,
              primaryColor: _green,
            ),
            child: probe,
          ),
        ),
      );
      expect(sdkBelowUi.brightness, Brightness.light);
      expect(sdkBelowUi.primary, _green);

      final uiBelowSdk = await read(
        tester,
        (probe) => CupertinoApp(
          theme: const CupertinoThemeData(
            brightness: Brightness.dark,
            primaryColor: _red,
          ),
          home: ui.CupertinoTheme(
            data: const ui.CupertinoThemeData(
              brightness: Brightness.light,
              primaryColor: _green,
            ),
            child: probe,
          ),
        ),
      );
      expect(uiBelowSdk.brightness, Brightness.light);
      expect(uiBelowSdk.primary, _green);
      expect(uiBelowSdk.label, CupertinoColors.label.color);
    }, skip: _oneCopy);

    testWidgets('resolves dynamic colors from the other library', (
      tester,
    ) async {
      // Flutter's systemRed in a cupertino_ui theme: cupertino_ui leaves it
      // unresolved, so the light red showed in a dark theme.
      final flutterColorInUi = await read(
        tester,
        (probe) => ui.CupertinoApp(
          theme: const ui.CupertinoThemeData(
            brightness: Brightness.dark,
            primaryColor: CupertinoColors.systemRed,
          ),
          home: probe,
        ),
      );
      expect(
        flutterColorInUi.primary.toARGB32(),
        CupertinoColors.systemRed.darkColor.toARGB32(),
      );

      final uiColorInFlutter = await read(
        tester,
        (probe) => CupertinoApp(
          theme: const CupertinoThemeData(
            brightness: Brightness.dark,
            primaryColor: ui.CupertinoColors.systemRed,
          ),
          home: probe,
        ),
      );
      expect(
        uiColorInFlutter.primary.toARGB32(),
        ui.CupertinoColors.systemRed.darkColor.toARGB32(),
      );
    }, skip: _oneCopy);

    testWidgets('reaches the native views', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      PlatformVersion.debugOverrideVersions(macOSVersion: 15);
      final created = <Map<Object?, Object?>>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final args = call.arguments as Map;
          final bytes = args['params'] as Uint8List?;
          created.add({
            'viewType': args['viewType'],
            if (bytes != null)
              ...const StandardMessageCodec().decodeMessage(
                    ByteData.sublistView(bytes),
                  )
                  as Map<Object?, Object?>,
          });
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        ),
      );

      await tester.pumpWidget(
        ui.CupertinoApp(
          theme: const ui.CupertinoThemeData(brightness: Brightness.dark),
          home: Center(
            child: Row(children: [CNSwitch(value: true, onChanged: (_) {})]),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final view = created.firstWhere(
        (p) => p['viewType'] == 'CupertinoNativeSwitch',
      );
      expect(view['isDark'], isTrue, reason: 'it was light before');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      debugDefaultTargetPlatformOverride = null;
      PlatformVersion.reset();
    }, skip: _oneCopy || _notOnMac);
  });

  group('fallbacks in an app built on cupertino_ui', () {
    Widget app(Widget home) => ui.CupertinoApp(
      theme: const ui.CupertinoThemeData(brightness: Brightness.dark),
      home: home,
    );

    testWidgets('a tab bar gets the theme and the localizations it needs', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.bottomCenter,
            child: CNTabBar(
              items: const [
                CNTabBarItem(label: 'Home'),
                CNTabBarItem(label: 'Search'),
              ],
              currentIndex: 0,
              onTap: (_) {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'it threw before');
      final bar = tester.element(find.byType(CupertinoTabBar));
      expect(CupertinoTheme.brightnessOf(bar), Brightness.dark);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      debugDefaultTargetPlatformOverride = null;
    }, skip: _oneCopy);

    testWidgets('a date picker opens its wheels', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await tester.pumpWidget(
        app(
          Center(
            child: CNDatePicker(
              value: DateTime(2026, 11, 30, 9, 41),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(CNDatePicker));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'it threw before');
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    }, skip: _oneCopy);

    testWidgets('an alert opens', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => Center(
              child: GestureDetector(
                onTap: () => CNAlert.show<void>(
                  context: context,
                  title: 'Saved',
                  actions: const [CNAlertAction(label: 'OK')],
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'it threw before');
      expect(find.text('Saved'), findsOneWidget);
      final dialog = tester.element(find.byType(CupertinoAlertDialog));
      expect(CupertinoTheme.brightnessOf(dialog), Brightness.dark);
      debugDefaultTargetPlatformOverride = null;
    }, skip: _oneCopy);
  });

  group('CNPopupGesture', () {
    for (final cupertinoUi in [false, true]) {
      testWidgets(
        'opens its menu in a CupertinoApp${cupertinoUi ? ' from cupertino_ui' : ''}',
        (tester) async {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          final home = Center(
            child: CNPopupGesture(
              items: const [CNPopupMenuItem(label: 'Copy')],
              onSelected: (_) {},
              child: const ColoredBox(
                key: Key('target'),
                color: Color(0xFF000000),
                child: SizedBox(width: 100, height: 100),
              ),
            ),
          );
          await tester.pumpWidget(
            cupertinoUi
                ? ui.CupertinoApp(home: home)
                : CupertinoApp(home: home),
          );
          await tester.longPress(find.byKey(const Key('target')));
          await tester.pumpAndSettle();
          // It looked up Material localizations, which no CupertinoApp has.
          expect(tester.takeException(), isNull);
          expect(find.text('Copy'), findsOneWidget);
          debugDefaultTargetPlatformOverride = null;
        },
        skip: cupertinoUi && _oneCopy,
      );
    }
  });
}
