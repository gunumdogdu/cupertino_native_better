import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// `CNTabBarItem.accessibilityIdentifier`: what UI tests (XCUITest, Appium)
/// find a tab by. The native-path tests run on a macOS 26+ host with the
/// target platform set to iOS; the fallback tests run anywhere.
void main() {
  final skip = !(Platform.isMacOS || Platform.isIOS);

  group('CNTabBar native identifiers', () {
    late List<MethodCall> calls;

    setUp(() => calls = <MethodCall>[]);

    void listen(WidgetTester tester) {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      for (var id = 0; id < 20; id++) {
        messenger.setMockMethodCallHandler(
          MethodChannel('CupertinoNativeTabBar_$id'),
          (call) async {
            calls.add(call);
            return call.method == 'getIntrinsicSize'
                ? {'width': 400.0, 'height': 63.0}
                : null;
          },
        );
      }
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
        for (var id = 0; id < 20; id++) {
          messenger.setMockMethodCallHandler(
            MethodChannel('CupertinoNativeTabBar_$id'),
            null,
          );
        }
      });
    }

    Map<Object?, Object?> creationParams() {
      final create = calls.lastWhere((c) => c.method == 'create');
      final bytes = (create.arguments as Map)['params'] as Uint8List;
      return const StandardMessageCodec().decodeMessage(
            ByteData.sublistView(bytes),
          )
          as Map<Object?, Object?>;
    }

    Future<void> pumpBar(
      WidgetTester tester,
      ValueListenable<List<CNTabBarItem>> items,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      listen(tester);
      await tester.pumpWidget(
        CupertinoApp(
          navigatorObservers: [CNTabBarRouteObserver()],
          home: ValueListenableBuilder<List<CNTabBarItem>>(
            valueListenable: items,
            builder: (_, list, _) => Align(
              alignment: Alignment.bottomCenter,
              child: CNTabBar(
                split: true,
                rightCount: 1,
                items: list,
                currentIndex: 0,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tearDownView(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      debugDefaultTargetPlatformOverride = null;
    }

    List<CNTabBarItem> items({String? inboxId, String? searchId}) => [
      CNTabBarItem(
        icon: const CNSymbol('tray'),
        accessibilityIdentifier: inboxId,
      ),
      const CNTabBarItem(icon: CNSymbol('archivebox')),
      CNTabBarItem(
        icon: const CNSymbol('magnifyingglass'),
        accessibilityIdentifier: searchId,
        onPressed: () {},
      ),
    ];

    testWidgets('a bar without identifiers sends none', (tester) async {
      await pumpBar(tester, ValueNotifier(items()));
      expect(creationParams().containsKey('accessibilityIdentifiers'), isFalse);
      await tearDownView(tester);
    }, skip: skip);

    testWidgets('identifiers are sent at creation, "" for none', (
      tester,
    ) async {
      await pumpBar(
        tester,
        ValueNotifier(items(inboxId: 'tab_inbox', searchId: 'tab_search')),
      );
      expect(creationParams()['accessibilityIdentifiers'], [
        'tab_inbox',
        '',
        'tab_search',
      ]);
      await tearDownView(tester);
    }, skip: skip);

    testWidgets('a changed identifier goes out with setItems', (tester) async {
      final list = ValueNotifier(items());
      await pumpBar(tester, list);
      calls.clear();

      list.value = items(inboxId: 'tab_inbox');
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final setItems = calls.where((c) => c.method == 'setItems').toList();
      expect(setItems, hasLength(1));
      expect((setItems.single.arguments as Map)['accessibilityIdentifiers'], [
        'tab_inbox',
        '',
        '',
      ]);
      await tearDownView(tester);
    }, skip: skip);

    testWidgets('an unchanged identifier sends no setItems', (tester) async {
      final list = ValueNotifier(items(inboxId: 'tab_inbox'));
      await pumpBar(tester, list);
      calls.clear();

      list.value = items(inboxId: 'tab_inbox');
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(calls.where((c) => c.method == 'setItems'), isEmpty);
      await tearDownView(tester);
    }, skip: skip);
  });

  group('CNTabBar fallback identifiers', () {
    testWidgets('each item exposes its Semantics.identifier', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        CupertinoApp(
          home: CupertinoPageScaffold(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: CNTabBar(
                items: const [
                  CNTabBarItem(
                    label: 'Home',
                    icon: CNSymbol('house'),
                    accessibilityIdentifier: 'tab_home',
                  ),
                  CNTabBarItem(label: 'Chat', icon: CNSymbol('message')),
                ],
                currentIndex: 0,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      );
      // Drain PlatformViewGuard's debounce timer.
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.bySemanticsIdentifier('tab_home'), findsOneWidget);
      expect(find.bySemanticsIdentifier(RegExp('.+')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a tap on the identified item reaches onTap', (tester) async {
      final semantics = tester.ensureSemantics();
      final taps = <int>[];
      await tester.pumpWidget(
        CupertinoApp(
          home: CupertinoPageScaffold(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: CNTabBar(
                items: const [
                  CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
                  CNTabBarItem(
                    label: 'Chat',
                    icon: CNSymbol('message'),
                    accessibilityIdentifier: 'tab_chat',
                  ),
                ],
                currentIndex: 0,
                onTap: taps.add,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.bySemanticsIdentifier('tab_chat'));
      expect(taps, [1]);
      semantics.dispose();
    });
  });
}
