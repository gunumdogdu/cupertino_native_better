// Issue #229: on iOS the glass draws its glow about 24 pt past its shape,
// and the engine draws Flutter content painted after a platform view above
// it only inside the view's bounds. The platform view is larger than the
// child by the glow's reach on each side, with the glass inset by as much
// (`inset`), so content painted later is drawn over the whole glow.

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _created = <Map<Object?, Object?>>[];
final _updates = <Map<Object?, Object?>>[];

void _mockNative(WidgetTester tester) {
  _created.clear();
  _updates.clear();
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
    call,
  ) async {
    if (call.method == 'create') {
      final args = call.arguments as Map;
      if (args['viewType'] == 'CupertinoNativeLiquidGlassContainer') {
        final bytes = args['params'] as Uint8List;
        _created.add(
          const StandardMessageCodec().decodeMessage(
                ByteData.sublistView(bytes),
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

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(CupertinoApp(home: Center(child: child)));
  // Platform views wait 500 ms after start-up in debug builds.
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

const _childKey = ValueKey('child');

Widget _glass({Color? tint}) => LiquidGlassContainer(
  config: LiquidGlassConfig(tint: tint),
  child: const SizedBox(key: _childKey, width: 160, height: 56),
);

void main() {
  final skip = !PlatformVersion.shouldUseNativeControls;

  for (final (platform, inset) in [
    (TargetPlatform.iOS, 24.0),
    (TargetPlatform.macOS, 12.0),
  ]) {
    group('LiquidGlassContainer on ${platform.name}', () {
      testWidgets('the view reaches $inset past the child on each side', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        _mockNative(tester);
        await _pump(tester, _glass());

        expect(_created.single['inset'], inset);
        final child = tester.getRect(find.byKey(_childKey));
        final view = platform == TargetPlatform.iOS
            ? find.byType(UiKitView)
            : find.byType(AppKitView);
        expect(tester.getRect(view), child.inflate(inset));
        // The glass keeps the child's size: the child, not the view, sizes
        // the container.
        expect(
          tester.getSize(find.byType(LiquidGlassContainer)),
          const Size(160, 56),
        );
        await _finish(tester);
      }, skip: skip);

      testWidgets('updateConfig sends the inset too', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        _mockNative(tester);
        await _pump(tester, _glass());
        await _pump(tester, _glass(tint: const Color(0xFF00FF00)));

        expect(_created, hasLength(1), reason: 'the view is kept');
        expect(_updates.last['inset'], inset);
        await _finish(tester);
      }, skip: skip);

      testWidgets('the view never takes touches', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        _mockNative(tester);
        await _pump(tester, _glass());

        final view = platform == TargetPlatform.iOS
            ? find.byType(UiKitView)
            : find.byType(AppKitView);
        expect(
          find.ancestor(of: view, matching: find.byType(IgnorePointer)),
          findsWidgets,
        );
        await _finish(tester);
      }, skip: skip);
    });
  }
}
