// Issue #239: on iOS the glass's platform view reaches 24 pt past the glass
// (#229). Past its page's edge, it lay over the page on top during a route
// transition, and a band of that page's background covered what it painted
// later. On the left and right the view now stops at the page's edge.

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _updates = <Map<Object?, Object?>>[];
final _created = <Map<Object?, Object?>>[];

void _mockNative(WidgetTester tester) {
  _updates.clear();
  _created.clear();
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
    call,
  ) async {
    if (call.method == 'create') {
      final args = call.arguments as Map;
      if (args['viewType'] == 'CupertinoNativeLiquidGlassContainer') {
        _created.add(
          const StandardMessageCodec().decodeMessage(
                ByteData.sublistView(args['params'] as Uint8List),
              )
              as Map<Object?, Object?>,
        );
      }
    }
    return null;
  });
  for (var id = 0; id < 30; id++) {
    messenger.setMockMethodCallHandler(
      MethodChannel('CupertinoNativeLiquidGlassContainer_$id'),
      (call) async {
        if (call.method == 'updateConfig') {
          _updates.add(call.arguments as Map<Object?, Object?>);
        }
        return null;
      },
    );
  }
  addTearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    for (var id = 0; id < 30; id++) {
      messenger.setMockMethodCallHandler(
        MethodChannel('CupertinoNativeLiquidGlassContainer_$id'),
        null,
      );
    }
  });
}

const _childKey = ValueKey('child');

Widget _page({
  required double sidePadding,
  TextDirection dir = TextDirection.ltr,
}) => Directionality(
  textDirection: dir,
  child: Align(
    alignment: Alignment.bottomCenter,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: sidePadding),
      child: LiquidGlassContainer(
        config: const LiquidGlassConfig(),
        child: const SizedBox(
          key: _childKey,
          width: double.infinity,
          height: 56,
        ),
      ),
    ),
  ),
);

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(CupertinoApp(home: page));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

void main() {
  final skip = !PlatformVersion.shouldUseNativeControls;

  testWidgets('12 pt from the page edges: the view stops at the edges', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    _mockNative(tester);
    await _pump(tester, _page(sidePadding: 12));

    final child = tester.getRect(find.byKey(_childKey));
    final view = tester.getRect(find.byType(UiKitView));
    expect(view.left, child.left - 12);
    expect(view.right, child.right + 12);
    expect(
      view.top,
      child.top - 24,
      reason: 'top and bottom keep the full outset',
    );
    expect(view.bottom, child.bottom + 24);
    final page = tester.getRect(find.byType(CupertinoApp));
    expect(view.left >= page.left && view.right <= page.right, isTrue);
    await _finish(tester);
  }, skip: skip);

  testWidgets('right to left: the same', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    _mockNative(tester);
    await _pump(tester, _page(sidePadding: 12, dir: TextDirection.rtl));

    final child = tester.getRect(find.byKey(_childKey));
    final view = tester.getRect(find.byType(UiKitView));
    expect(view.left, child.left - 12);
    expect(view.right, child.right + 12);
    await _finish(tester);
  }, skip: skip);

  testWidgets('more than 24 pt of room: the full outset, as in #229', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    _mockNative(tester);
    await _pump(tester, _page(sidePadding: 40));

    final child = tester.getRect(find.byKey(_childKey));
    expect(tester.getRect(find.byType(UiKitView)), child.inflate(24));
    await _finish(tester);
  }, skip: skip);

  testWidgets('the native view is told the clamped sides', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    _mockNative(tester);
    await _pump(tester, _page(sidePadding: 12));

    expect(_updates, isNotEmpty);
    expect(_updates.last['inset'], 24);
    expect(_updates.last['insetLeft'], 12);
    expect(_updates.last['insetRight'], 12);
    await _finish(tester);
  }, skip: skip);

  testWidgets('the native view is created at its final size', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    _mockNative(tester);
    await _pump(tester, _page(sidePadding: 12));

    expect(_created, hasLength(1));
    expect(_created.single['inset'], 24);
    expect(_created.single['insetLeft'], 12);
    expect(_created.single['insetRight'], 12);
    await _finish(tester);
  }, skip: skip);
}
