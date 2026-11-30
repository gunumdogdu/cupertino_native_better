import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/slice_bridge.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #205: an opaque route shows the page under it while it slides in or out.
/// With two native views live on that page, the Flutter content the route
/// paints after a native view of its own fell into the engine's overlay span
/// for the whole push and pop, as in a modal (#192). The view now bridges
/// while its route, or the route over it, is in a transition, and draws the
/// bridge from the route's overlay too, for a clip around the view.
///
/// The in-place draw is painted once, when the route starts to move, and
/// then moved with the route's content without being painted again. So it
/// reaches two screen lengths past each edge: the pushed page paints it
/// while still at the right edge, a sheet while still below the screen.
void main() {
  final skip = !(Platform.isMacOS || Platform.isIOS);
  const pushedKey = Key('pushed');
  const bridgePaint = Color(0x01000000);

  void listen(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (_) async => null,
    );
    for (var id = 0; id < 40; id++) {
      messenger.setMockMethodCallHandler(
        MethodChannel('CupertinoNativeSwitch_$id'),
        (_) async => null,
      );
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 40; id++) {
        messenger.setMockMethodCallHandler(
          MethodChannel('CupertinoNativeSwitch_$id'),
          null,
        );
      }
    });
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Widget nativeSwitch() =>
      CNSwitch(value: true, autoHideOnModal: false, onChanged: (_) {});

  /// A page with [count] live switches spread from top to bottom.
  Future<GlobalKey<NavigatorState>> pumpPage(
    WidgetTester tester, {
    required int count,
  }) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        navigatorObservers: [CNTabBarRouteObserver()],
        home: CupertinoPageScaffold(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < count; i++) Center(child: nativeSwitch()),
            ],
          ),
        ),
      ),
    );
    await settle(tester);
    return navigator;
  }

  /// Pushes an opaque page whose native view sits in a clipping `Stack`,
  /// with Flutter content painted after it.
  void push(GlobalKey<NavigatorState> navigator) {
    navigator.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => CupertinoPageScaffold(
          child: SizedBox(
            key: pushedKey,
            height: 300,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Color(0xFF0000FF)),
                ),
                Positioned(right: 16, bottom: 16, child: nativeSwitch()),
                const Positioned(
                  left: 16,
                  bottom: 16,
                  child: Text('Painted after the switch'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    debugDefaultTargetPlatformOverride = null;
  }

  Finder named(String type, {Finder? within}) {
    final finder = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == type,
      skipOffstage: false,
    );
    return within == null
        ? finder
        : find.descendant(of: within, matching: finder, skipOffstage: false);
  }

  final drawsBridge = paints
    ..rect(color: bridgePaint, style: PaintingStyle.stroke);

  bool draws(RenderObject? ro) =>
      (drawsBridge as Matcher).matches(ro, <dynamic, dynamic>{});

  int overlayDraws() => named(
    '_OverlayBridge',
  ).evaluate().where((e) => draws(e.renderObject)).length;

  RenderObject pushedBridge(WidgetTester tester) =>
      tester.renderObject(named('_SliceBridge', within: find.byKey(pushedKey)));

  /// The rect [ro] draws for the bridge, in its own coordinates.
  Rect? drawnRect(RenderObject ro) {
    Rect? rect;
    final matcher = paints
      ..something((method, args) {
        if (method != #drawRect) return false;
        final paint = args[1] as Paint;
        if (paint.color.toARGB32() != bridgePaint.toARGB32()) return false;
        rect = args[0] as Rect;
        return true;
      });
    return (matcher as Matcher).matches(ro, <dynamic, dynamic>{}) ? rect : null;
  }

  /// Whether [local], drawn by [box] earlier, covers the screen where [box]
  /// is now.
  bool coversScreen(WidgetTester tester, RenderBox box, Rect local) {
    final view = tester.view;
    final screen = Offset.zero & view.physicalSize / view.devicePixelRatio;
    final now = MatrixUtils.transformRect(box.getTransformTo(null), local);
    return now.left < screen.left &&
        now.top < screen.top &&
        now.right > screen.right &&
        now.bottom > screen.bottom;
  }

  testWidgets(
    'a native view in an opaque route bridges while the route slides in '
    'and out over two live views, and not at rest',
    (tester) async {
      final navigator = await pumpPage(tester, count: 2);
      push(navigator);
      // Mid-push: the page under is still painted.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(CNSliceBridge.debugLiveCount, 3);
      expect(draws(pushedBridge(tester)), isTrue);
      expect(overlayDraws(), 1, reason: 'only the pushed view, unclipped');

      // At rest the page under isn't painted: nothing is drawn.
      await settle(tester);
      expect(draws(pushedBridge(tester)), isFalse);
      expect(overlayDraws(), 0);

      // Mid-pop: the page under shows again.
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(draws(pushedBridge(tester)), isTrue);
      expect(overlayDraws(), 1);

      await settle(tester);
      expect(CNSliceBridge.debugLiveCount, 2);
      expect(overlayDraws(), 0);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets('over one live view there is no span: nothing drawn mid-push', (
    tester,
  ) async {
    final navigator = await pumpPage(tester, count: 1);
    push(navigator);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(draws(pushedBridge(tester)), isFalse);
    expect(overlayDraws(), 0);
    await settle(tester);
    await close(tester);
  }, skip: skip);

  testWidgets('the views on the page under do not draw while it is covered', (
    tester,
  ) async {
    // They are in a transition too (the route over them slides in), but
    // only one native view is live in other routes: the pushed one.
    final navigator = await pumpPage(tester, count: 2);
    push(navigator);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final pushed = pushedBridge(tester);
    for (final element in named('_SliceBridge').evaluate()) {
      if (identical(element.renderObject, pushed)) continue;
      expect(draws(element.renderObject), isFalse);
    }
    await settle(tester);
    await close(tester);
  }, skip: skip);

  testWidgets(
    'the draw painted as the push starts still covers the screen once the '
    'route has moved it',
    (tester) async {
      final navigator = await pumpPage(tester, count: 2);
      push(navigator);
      // The first frame that draws it: the pushed page is near the right
      // edge.
      Rect? local;
      for (var i = 0; i < 6 && local == null; i++) {
        await tester.pump(const Duration(milliseconds: 8));
        final bridge = named('_SliceBridge', within: find.byKey(pushedKey));
        if (bridge.evaluate().isEmpty) continue;
        local = drawnRect(pushedBridge(tester));
      }
      expect(local, isNotNull);
      final box = pushedBridge(tester) as RenderBox;
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      double pageX() => tester.getTopLeft(find.byKey(pushedKey)).dx;
      expect(pageX(), greaterThan(width / 2));
      expect(coversScreen(tester, box, local!), isTrue);

      // The transition moves the page's layer; this draw isn't painted
      // again.
      await tester.pump(const Duration(milliseconds: 250));
      expect(pageX(), lessThan(width / 4));
      expect(drawnRect(box), isNotNull, reason: 'still in the transition');
      expect(coversScreen(tester, box, local), isTrue);

      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'in a sheet with two native views, the draw painted below the screen '
    'still covers it once the sheet is up',
    (tester) async {
      final navigator = await pumpPage(tester, count: 2);
      const sheetKey = Key('sheet');
      showCupertinoModalPopup<void>(
        context: navigator.currentContext!,
        builder: (_) => ColoredBox(
          key: sheetKey,
          color: const Color(0xFFFFFFFF),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              nativeSwitch(),
              const SizedBox(height: 24, child: Text('After the first')),
              nativeSwitch(),
            ],
          ),
        ),
      );
      final first = named('_SliceBridge', within: find.byKey(sheetKey)).first;
      Rect? local;
      RenderBox? box;
      for (var i = 0; i < 6 && local == null; i++) {
        await tester.pump(const Duration(milliseconds: 8));
        if (first.evaluate().isEmpty) continue;
        box = tester.renderObject(first) as RenderBox;
        local = drawnRect(box);
      }
      expect(local, isNotNull);
      final height =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final paintedAt = box!.localToGlobal(Offset.zero).dy;
      expect(paintedAt, greaterThan(height * 0.75));

      await settle(tester);
      expect(box.localToGlobal(Offset.zero).dy, lessThan(paintedAt));
      expect(coversScreen(tester, box, local!), isTrue);
      navigator.currentState!.pop();
      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );
}
