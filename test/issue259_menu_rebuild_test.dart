import 'dart:async';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/native_menu_callbacks.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #259: a menu that is open keeps the entries it opened with while its
/// widget is rebuilt with new entries and a new callback. A choice must run
/// the callback that came with the entries chosen, not the newest one.
void main() {
  group('NativeMenuCallbacks', () {
    test('a new menu gets a new version; an equal one keeps it', () {
      final callbacks = NativeMenuCallbacks<String>();
      expect(callbacks.update({'labels': 'a'}, 'first'), isTrue);
      expect(callbacks.version, 1);
      expect(callbacks.update({'labels': 'a'}, 'second'), isFalse);
      expect(callbacks.version, 1);
      expect(callbacks.callbackFor(1), 'second');
      expect(callbacks.update({'labels': 'b'}, 'third'), isTrue);
      expect(callbacks.version, 2);
      expect(callbacks.callbackFor(1), 'second');
      expect(callbacks.callbackFor(2), 'third');
    });

    test('an unknown or missing version gets the newest callback', () {
      final callbacks = NativeMenuCallbacks<String>()
        ..update('a', 'first')
        ..update('b', 'second');
      expect(callbacks.callbackFor(null), 'second');
      expect(callbacks.callbackFor(99), 'second');
      expect(callbacks.callbackFor(1.0), 'first');
    });

    test('refresh hands the newest menu a new callback', () {
      final callbacks = NativeMenuCallbacks<String>()..refresh('none');
      expect(callbacks.callbackFor(null), isNull);
      callbacks
        ..update('a', 'first')
        ..update('b', 'second')
        ..refresh('third');
      expect(callbacks.callbackFor(1), 'first');
      expect(callbacks.callbackFor(2), 'third');
    });

    test('icon bytes count by content', () {
      final callbacks = NativeMenuCallbacks<String>();
      callbacks.update({
        'icon': Uint8List.fromList([1, 2]),
      }, 'a');
      expect(
        callbacks.update({
          'icon': Uint8List.fromList([1, 2]),
        }, 'b'),
        isFalse,
      );
      expect(
        callbacks.update({
          'icon': Uint8List.fromList([1, 3]),
        }, 'c'),
        isTrue,
      );
    });

    test('keeps the newest menus only', () {
      final callbacks = NativeMenuCallbacks<int>();
      for (var i = 1; i <= NativeMenuCallbacks.kept + 10; i++) {
        callbacks.update(i, i);
      }
      expect(callbacks.callbackFor(1), NativeMenuCallbacks.kept + 10);
      expect(callbacks.callbackFor(11), 11);
    });
  });

  group('CNContextMenu', () {
    testWidgets('the native menu runs the callback it opened with', (
      tester,
    ) async {
      final host = _Host();
      final reply = Completer<List<int>?>();
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('cn_context_menu'),
        (call) => call.method == 'show' ? reply.future : Future.value(),
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          const MethodChannel('cn_context_menu'),
          null,
        ),
      );
      final key = GlobalKey<CNContextMenuState>();
      await _withPlatform(TargetPlatform.iOS, () async {
        await tester.pumpWidget(
          host.app(
            (label, onSelected) => CNContextMenu(
              key: key,
              items: [CNPopupMenuItem(label: label)],
              onSelected: (_) => onSelected(),
              child: const SizedBox(width: 100, height: 60),
            ),
          ),
        );
        final opened = key.currentState!.showMenu();
        await tester.pump();

        host.flip(); // The menu is open, showing "Exclude day".
        await tester.pump();
        reply.complete([0]);
        await opened;
        await tester.pump();

        expect(host.ran, ['Exclude day']);
      });
    });

    testWidgets('a rebuild with the same items runs the newest callback', (
      tester,
    ) async {
      final items = [const CNPopupMenuItem(label: 'Copy')];
      final ran = <String>[];
      final reply = Completer<List<int>?>();
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('cn_context_menu'),
        (call) => call.method == 'show' ? reply.future : Future.value(),
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          const MethodChannel('cn_context_menu'),
          null,
        ),
      );
      final key = GlobalKey<CNContextMenuState>();
      Widget build(String name) => CupertinoApp(
        home: Center(
          child: CNContextMenu(
            key: key,
            items: items,
            onSelected: (_) => ran.add(name),
            child: const SizedBox(width: 100, height: 60),
          ),
        ),
      );
      await _withPlatform(TargetPlatform.iOS, () async {
        await tester.pumpWidget(build('old'));
        final opened = key.currentState!.showMenu();
        await tester.pump();
        await tester.pumpWidget(build('new'));
        reply.complete([0]);
        await opened;
        await tester.pump();

        expect(ran, ['new']);
      });
    });

    testWidgets('the action sheet fallback runs the callback it opened with', (
      tester,
    ) async {
      final host = _Host();
      final key = GlobalKey<CNContextMenuState>();
      await tester.pumpWidget(
        host.app(
          (label, onSelected) => CNContextMenu(
            key: key,
            items: [CNPopupMenuItem(label: label)],
            onSelected: (_) => onSelected(),
            child: const SizedBox(width: 100, height: 60),
          ),
        ),
      );
      unawaited(key.currentState!.showMenu());
      await tester.pumpAndSettle();
      expect(find.text('Exclude day'), findsOneWidget);

      host.flip();
      await tester.pump();
      await tester.tap(find.text('Exclude day'));
      await tester.pumpAndSettle();

      expect(host.ran, ['Exclude day']);
    });

    group('with showsPreview', () {
      late List<MethodCall> calls;

      Future<void> pumpPreview(WidgetTester tester, _Host host) async {
        calls = [];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
          call,
        ) async {
          calls.add(call);
          return null;
        });
        for (var id = 0; id < 20; id++) {
          messenger.setMockMethodCallHandler(
            MethodChannel('CNContextMenuPreview_$id'),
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
              MethodChannel('CNContextMenuPreview_$id'),
              null,
            );
          }
        });
        await tester.pumpWidget(
          host.app(
            (label, onSelected) => CNContextMenu(
              showsPreview: true,
              items: [CNPopupMenuItem(label: label)],
              onSelected: (_) => onSelected(),
              child: const SizedBox(width: 100, height: 60),
            ),
          ),
        );
        await _settle(tester);
      }

      List<Map> setMenus() => [
        for (final c in calls)
          if (c.method == 'setMenu') c.arguments as Map,
      ];

      int viewId() =>
          ((calls.lastWhere((c) => c.method == 'create').arguments as Map)['id']
                  as num)
              .toInt();

      Future<void> selected(WidgetTester tester, Object? version) =>
          tester.binding.defaultBinaryMessenger.handlePlatformMessage(
            'CNContextMenuPreview_${viewId()}',
            const StandardMethodCodec().encodeMethodCall(
              MethodCall('selected', {
                'path': [0],
                'version': ?version,
              }),
            ),
            (_) {},
          );

      Future<void> tearDownView(WidgetTester tester) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 3));
        debugDefaultTargetPlatformOverride = null;
      }

      testWidgets('a choice runs the callback of the menu it came from', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final host = _Host();
        await pumpPreview(tester, host);
        final first = setMenus().single['version'];
        expect(first, isA<int>());

        host.flip();
        await _settle(tester);
        final second = setMenus().last['version'];
        expect(setMenus(), hasLength(2));
        expect(second, isNot(first));

        // The menu opened before the flip still shows "Exclude day".
        await selected(tester, first);
        await selected(tester, second);
        // An older native side sends no version: the newest menu.
        await selected(tester, null);
        expect(host.ran, ['Exclude day', 'Include day', 'Include day']);

        await tearDownView(tester);
      });

      testWidgets('an equal rebuild sends nothing and runs the newest '
          'callback', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final host = _Host();
        await pumpPreview(tester, host);
        final first = setMenus().single['version'];

        host.rebuild(); // New items list and closure, same entries.
        await _settle(tester);
        expect(setMenus(), hasLength(1));

        await selected(tester, first);
        expect(host.ran, ['Exclude day (build 1)']);

        await tearDownView(tester);
      });
    });
  });

  group('CNTabBar', () {
    testWidgets('the fallback sheet runs the callback it opened with', (
      tester,
    ) async {
      final host = _Host();
      await tester.pumpWidget(
        host.app(
          (label, onSelected) => CNTabBar(
            items: [
              const CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
              CNTabBarItem(
                label: 'Day',
                icon: const CNSymbol('plus'),
                menuItems: [CNPopupMenuItem(label: label)],
              ),
            ],
            currentIndex: 0,
            onTap: (_) {},
            onMenuSelected: (_, _) => onSelected(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();

      host.flip();
      await tester.pump();
      await tester.tap(find.text('Exclude day'));
      await tester.pumpAndSettle();

      expect(host.ran, ['Exclude day']);
    });

    testWidgets(
      'a native choice runs the callback of the menus it came from',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final calls = <MethodCall>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
          call,
        ) async {
          if (call.method == 'create' &&
              (call.arguments as Map)['viewType'] == 'CNSliceSentinel') {
            return null;
          }
          calls.add(call);
          return null;
        });
        for (var id = 0; id < 20; id++) {
          messenger.setMockMethodCallHandler(
            MethodChannel('CupertinoNativeTabBar_$id'),
            (call) async {
              calls.add(call);
              if (call.method == 'getIntrinsicSize') {
                return {'width': 400.0, 'height': 63.0};
              }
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
              MethodChannel('CupertinoNativeTabBar_$id'),
              null,
            );
          }
        });

        final host = _Host();
        await tester.pumpWidget(
          host.app(
            (label, onSelected) => Align(
              alignment: Alignment.bottomCenter,
              child: CNTabBar(
                items: [
                  const CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
                  CNTabBarItem(
                    label: 'Day',
                    icon: const CNSymbol('plus'),
                    menuItems: [CNPopupMenuItem(label: label)],
                  ),
                ],
                currentIndex: 0,
                onTap: (_) {},
                onMenuSelected: (_, _) => onSelected(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        await _settle(tester, times: 10);

        final create = calls.lastWhere((c) => c.method == 'create');
        final params =
            const StandardMessageCodec().decodeMessage(
                  ByteData.sublistView(
                    (create.arguments as Map)['params'] as Uint8List,
                  ),
                )
                as Map;
        final first = params['menusVersion'];
        expect(first, isA<int>());
        final id = ((create.arguments as Map)['id'] as num).toInt();

        host.flip();
        await _settle(tester);
        final setMenus = calls.where((c) => c.method == 'setMenus').toList();
        expect(setMenus, hasLength(1));
        final second = (setMenus.single.arguments as Map)['version'];
        expect(second, isNot(first));

        Future<void> chose(Object? version) => messenger.handlePlatformMessage(
          'CupertinoNativeTabBar_$id',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('menuSelected', {
              'index': 1,
              'path': [0],
              'version': ?version,
            }),
          ),
          (_) {},
        );
        await chose(first);
        await chose(second);
        await chose(null);
        expect(host.ran, ['Exclude day', 'Include day', 'Include day']);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        debugDefaultTargetPlatformOverride = null;
      },
      // The native bar needs a host that runs it (macOS 26+).
      skip: !(Platform.isMacOS || Platform.isIOS),
    );
  });

  testWidgets('CNPopupMenuButton fallback runs the callbacks it opened with', (
    tester,
  ) async {
    final host = _Host();
    final paths = <List<int>>[];
    await tester.pumpWidget(
      host.app(
        (label, onSelected) => CNPopupMenuButton(
          buttonLabel: 'Popup',
          items: [CNPopupMenuItem(label: label)],
          onSelected: (_) => onSelected(),
          onPathSelected: paths.add,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Popup'));
    await tester.pumpAndSettle();

    host.flip();
    await tester.pump();
    await tester.tap(find.text('Exclude day'));
    await tester.pumpAndSettle();

    expect(host.ran, ['Exclude day']);
    expect(paths, [
      [0],
    ]);
  });

  testWidgets('CNToolbarMenu fallback runs the callback it opened with', (
    tester,
  ) async {
    final host = _Host();
    await tester.pumpWidget(
      host.app(
        (label, onSelected) => CNToolbar(
          items: [
            CNToolbarMenu(
              id: 'day',
              label: 'Toolbar',
              items: [CNPopupMenuItem(label: label)],
              onSelected: (_) => onSelected(),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Toolbar'));
    await tester.pumpAndSettle();

    host.flip();
    await tester.pump();
    await tester.tap(find.text('Exclude day'));
    await tester.pumpAndSettle();

    expect(host.ran, ['Exclude day']);
  });
}

/// A page whose menu entry reads "Exclude day" until [flip], then "Include
/// day"; each build makes new items and a new callback, as a page whose
/// menu depends on its state does.
class _Host {
  final ValueNotifier<(bool, int)> _state = ValueNotifier((false, 0));
  final List<String> ran = [];

  void flip() => _state.value = (!_state.value.$1, _state.value.$2);

  /// Builds again with the same entries.
  void rebuild() => _state.value = (_state.value.$1, _state.value.$2 + 1);

  Widget app(Widget Function(String label, VoidCallback onSelected) menu) =>
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: Center(
            child: ValueListenableBuilder<(bool, int)>(
              valueListenable: _state,
              builder: (_, state, _) {
                final label = state.$1 ? 'Include day' : 'Exclude day';
                final build = state.$2;
                return menu(
                  label,
                  () => ran.add(build == 0 ? label : '$label (build $build)'),
                );
              },
            ),
          ),
        ),
      );
}

Future<void> _settle(WidgetTester tester, {int times = 6}) async {
  for (var i = 0; i < times; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Runs [body] with [debugDefaultTargetPlatformOverride] set, clearing it
/// inside the test body, where `testWidgets` checks it.
Future<void> _withPlatform(
  TargetPlatform platform,
  Future<void> Function() body,
) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}
