import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/slice_bridge.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #205: an opaque route shows the page under it while it slides in or out.
/// With two native views live on that page, the Flutter content the route
/// paints after a native view of its own fell into the engine's overlay span
/// for the whole push and pop, as in a modal (#192). The view now bridges
/// while its route, or the route over it, is in a transition, and draws the
/// bridge from the route's overlay too, since a clip around the view (a
/// `Stack`) removes the in-place draw.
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
}
