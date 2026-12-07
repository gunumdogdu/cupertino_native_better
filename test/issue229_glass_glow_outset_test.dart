// Issue #229: on iOS the glass drew its glow past the native view's bounds.
// The engine draws Flutter content painted after a platform view above it
// only inside the view's bounds, so a snack bar sliding out through a glass
// bar got a lighter band with a hard edge along the view's edge.
//
// The native view is now larger than the child by the glow's reach on each
// side, with the glass inset by as much, as on macOS: the glow stays inside
// the view, and the layout, the touches and the halo containment stay as
// they were.

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'native_view_finder.dart';

const String _viewType = 'CupertinoNativeLiquidGlassContainer';

/// How far past its shape the iOS glass draws its glow.
const double _reach = 24;

void main() {
  final skip = !PlatformVersion.shouldUseNativeControls;

  /// Creation params of each glass container created, in order.
  final created = <Map<Object?, Object?>>[];

  /// Calls to the glass containers' channels, in order.
  final calls = <MethodCall>[];
  final navigator = GlobalKey<NavigatorState>();

  void mockNative(WidgetTester tester) {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    created.clear();
    calls.clear();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      final args = call.arguments;
      if (call.method == 'create' &&
          args is Map &&
          args['viewType'] == _viewType) {
        created.add(
          const StandardMessageCodec().decodeMessage(
                ByteData.sublistView(args['params'] as Uint8List),
              )
              as Map<Object?, Object?>,
        );
      }
      return null;
    });
    for (var id = 0; id < 30; id++) {
      messenger.setMockMethodCallHandler(MethodChannel('${_viewType}_$id'), (
        call,
      ) async {
        calls.add(call);
        return null;
      });
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 30; id++) {
        messenger.setMockMethodCallHandler(
          MethodChannel('${_viewType}_$id'),
          null,
        );
      }
    });
  }

  /// Pumps [child] in the middle of a page and waits out the platform view
  /// start-up.
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Alignment alignment = Alignment.center,
  }) async {
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        navigatorObservers: <NavigatorObserver>[CNTabBarRouteObserver()],
        home: CupertinoPageScaffold(
          child: Align(alignment: alignment, child: child),
        ),
      ),
    );
    // Platform views wait 500 ms after start-up in debug builds.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }

  /// Removes the views and the platform override inside the test body, as
  /// the binding checks the override is unset when the body returns.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  }

  Widget glass({
    Key? key,
    LiquidGlassConfig config = const LiquidGlassConfig(),
    bool autoHideOnModal = true,
    Widget? child,
  }) => LiquidGlassContainer(
    key: key,
    config: config,
    autoHideOnModal: autoHideOnModal,
    child: child ?? const SizedBox(width: 160, height: 56),
  );

  testWidgets(
    'the native view is larger than the child by the glow\'s reach on each '
    'side, and the glass is inset by as much',
    (tester) async {
      mockNative(tester);
      const key = ValueKey('glass');
      await pump(tester, glass(key: key));

      expect(created.single['inset'], _reach);
      final box = tester.getRect(find.byKey(key));
      expect(box.size, const Size(160, 56), reason: 'laid out as the child');
      expect(tester.getRect(findNativeView()), box.inflate(_reach));
      await finish(tester);
    },
    skip: skip,
  );

  testWidgets('updateConfig keeps the inset', (tester) async {
    mockNative(tester);
    const key = ValueKey('glass');
    await pump(tester, glass(key: key));
    expect(calls.where((c) => c.method == 'updateConfig'), isEmpty);

    await pump(
      tester,
      glass(
        key: key,
        config: const LiquidGlassConfig(
          shape: CNGlassEffectShape.rect,
          cornerRadius: 20,
        ),
      ),
    );

    expect(created, hasLength(1), reason: 'the view is kept');
    final update = calls.lastWhere((c) => c.method == 'updateConfig');
    expect((update.arguments as Map)['inset'], _reach);
    expect((update.arguments as Map)['shape'], 'rect');
    await finish(tester);
  }, skip: skip);

  testWidgets(
    'taps in the outset reach the Flutter content under it, and the child '
    'still takes its own',
    (tester) async {
      mockNative(tester);
      var under = 0;
      var inside = 0;
      const key = ValueKey('glass');
      await pump(
        tester,
        SizedBox(
          width: 400,
          height: 300,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => under++,
                ),
              ),
              Center(
                child: glass(
                  key: key,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => inside++,
                    child: const SizedBox(width: 160, height: 56),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      final box = tester.getRect(find.byKey(key));
      final view = tester.getRect(findNativeView());

      // Inside the native view, outside the child.
      final ring = box.bottomCenter + const Offset(0, _reach / 2);
      expect(view.contains(ring), isTrue);
      await tester.tapAt(ring);
      expect(under, 1);
      expect(inside, 0);

      await tester.tapAt(box.center);
      expect(inside, 1);
      expect(under, 1);
      await finish(tester);
    },
    skip: skip,
  );

  testWidgets(
    'a sheet in the glow\'s reach is cut only past the larger view, in its '
    'coordinates (#156)',
    (tester) async {
      mockNative(tester);
      // The 56 pt child ends 8 pt above the 200 pt sheet's top edge (400),
      // so the sheet reaches 16 pt into the larger view.
      const key = ValueKey('glass');
      await pump(
        tester,
        glass(key: key, autoHideOnModal: false),
        alignment: const Alignment(0, 0.2353),
      );
      final box = tester.getRect(find.byKey(key));
      expect(400 - box.bottom, moreOrLessEquals(8, epsilon: 0.5));
      final view = tester.getRect(findNativeView());
      calls.clear();

      showCupertinoModalPopup<void>(
        context: navigator.currentContext!,
        builder: (_) => Container(height: 200, color: const Color(0xFFFFFFFF)),
      );
      await tester.pumpAndSettle();

      final sent = calls.lastWhere((c) => c.method == 'setTransitioning');
      final args = sent.arguments as Map;
      expect(args['active'], isFalse, reason: 'the glass is not flattened');
      final cuts = <Rect>[
        for (final c in args['cuts'] as List)
          Rect.fromLTRB(
            (c as List)[0] as double,
            c[1] as double,
            c[2] as double,
            c[3] as double,
          ),
      ];
      // Inside the view, Flutter draws the sheet above the glow: what it
      // covers there needs no cut.
      final bounds = Offset.zero & view.size;
      expect(cuts, isNotEmpty);
      for (final cut in cuts) {
        expect(cut.overlaps(bounds), isFalse, reason: '$cut');
      }
      expect(cuts.map((c) => c.top), contains(bounds.bottom));

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      await finish(tester);
    },
    skip: skip,
  );

  testWidgets('macOS keeps its 12 pt shadow outset', (tester) async {
    mockNative(tester);
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    const key = ValueKey('glass');
    await pump(tester, glass(key: key));

    expect(created.single['inset'], 12);
    expect(
      tester.getRect(findNativeView()),
      tester.getRect(find.byKey(key)).inflate(12),
    );
    await finish(tester);
  }, skip: skip);
}
