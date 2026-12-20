import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// `CNTabBar.onItemFrames` (PR #258): the native bar reports each item's
/// icon frame in its own view's coordinates, and the callback gets them in
/// the bar's coordinates, which stay right wherever the bar is moved.
void main() {
  late List<MethodCall> calls;

  Future<int> pumpBar(
    WidgetTester tester,
    ValueListenable<double> lift,
    List<List<Rect>?> reported,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    calls = [];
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
          if (call.method == 'getIntrinsicSize') {
            return {'width': 400.0, 'height': 63.0};
          }
          return null;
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

    await tester.pumpWidget(
      CupertinoApp(
        home: ValueListenableBuilder<double>(
          valueListenable: lift,
          builder: (_, bottom, _) => Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: CNTabBar(
                items: const [
                  CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
                  CNTabBarItem(label: 'Settings', icon: CNSymbol('gear')),
                ],
                currentIndex: 0,
                onTap: (_) {},
                onItemFrames: reported.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final create = calls.lastWhere((c) => c.method == 'create');
    return ((create.arguments as Map)['id'] as num).toInt();
  }

  Future<void> fromNative(WidgetTester tester, int id, Object? frames) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'CupertinoNativeTabBar_$id',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('itemFrames', frames),
        ),
        (_) {},
      );

  Future<void> tearDownBar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    debugDefaultTargetPlatformOverride = null;
  }

  final skip = !(Platform.isMacOS || Platform.isIOS);

  testWidgets('frames come in the bar\'s coordinates, wherever it is', (
    tester,
  ) async {
    final lift = ValueNotifier(0.0);
    final reported = <List<Rect>?>[];
    final id = await pumpBar(tester, lift, reported);

    await fromNative(tester, id, [
      [40.0, 20.0, 28.0, 28.0],
      [120.5, 21.0, 30.0, 26.0],
    ]);
    expect(reported, [
      [
        const Rect.fromLTWH(40, 20, 28, 28),
        const Rect.fromLTWH(120.5, 21, 30, 26),
      ],
    ]);
    expect(
      tester.getTopLeft(find.byType(CNTabBar)).dy,
      greaterThan(0),
      reason: 'the bar is not at the top of the screen',
    );

    // The bar moves without the native bar laying out again: nothing new
    // is reported, and the frames it reported still hold.
    lift.value = 160;
    await tester.pump();
    expect(reported, hasLength(1));

    await tearDownBar(tester);
  }, skip: skip);

  testWidgets('null or malformed frames report null', (tester) async {
    final reported = <List<Rect>?>[];
    final id = await pumpBar(tester, ValueNotifier(0), reported);

    await fromNative(tester, id, null);
    await fromNative(tester, id, [
      [1.0, 2.0],
    ]);
    expect(reported, [null, null]);

    await fromNative(tester, id, [
      [0.0, 0.0, 10.0, 10.0],
    ]);
    expect(
      () => reported.last!.add(Rect.zero),
      throwsUnsupportedError,
      reason: 'the list handed out is unmodifiable',
    );

    await tearDownBar(tester);
  }, skip: skip);
}
