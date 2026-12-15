import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/slice_bridge.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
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

  /// The overlay draws, of the views [within] if given. While a route is
  /// over the page under, one of its views draws there too (#254).
  int overlayDraws({Finder? within}) => named(
    '_OverlayBridge',
    within: within,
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
      expect(
        overlayDraws(within: find.byKey(pushedKey)),
        1,
        reason: 'the pushed view, unclipped',
      );
      expect(overlayDraws(), 2, reason: 'and one after the page under');

      // At rest the page under isn't painted: nothing is drawn.
      await settle(tester);
      expect(draws(pushedBridge(tester)), isFalse);
      expect(overlayDraws(within: find.byKey(pushedKey)), 0);

      // Mid-pop: the page under shows again.
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(draws(pushedBridge(tester)), isTrue);
      expect(overlayDraws(), 2);

      await settle(tester);
      expect(CNSliceBridge.debugLiveCount, 2);
      expect(overlayDraws(), 0);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'over one live view there is no span: the pushed view draws nothing '
    'mid-push',
    (tester) async {
      final navigator = await pumpPage(tester, count: 1);
      push(navigator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(draws(pushedBridge(tester)), isFalse);
      expect(overlayDraws(within: find.byKey(pushedKey)), 0);
      // Only the draw after the page under (#254).
      expect(overlayDraws(), 1);
      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );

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

  group('native views under a clip (follow-up)', () {
    /// The native views in the scene, in paint order, with their rects on
    /// screen.
    List<({int id, Rect rect})> platformViews(WidgetTester tester) {
      final out = <({int id, Rect rect})>[];
      void walk(Layer? layer, Matrix4 transform) {
        for (var child = layer; child != null; child = child.nextSibling) {
          var m = transform;
          if (child is OffsetLayer && child.offset != Offset.zero) {
            m = m.clone()
              ..translateByDouble(child.offset.dx, child.offset.dy, 0, 1);
          }
          if (child is TransformLayer && child.transform != null) {
            m = m.clone()..multiply(child.transform!);
          }
          if (child is PlatformViewLayer) {
            out.add((
              id: child.viewId,
              rect: MatrixUtils.transformRect(m, child.rect),
            ));
          }
          if (child is ContainerLayer) walk(child.firstChild, m);
        }
      }

      final root = tester.binding.renderViews.first.debugLayer;
      final dpr = tester.view.devicePixelRatio;
      walk(root, Matrix4.diagonal3Values(1 / dpr, 1 / dpr, 1));
      return out;
    }

    Rect screen(WidgetTester tester) =>
        Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

    bool covers(Rect outer, Rect inner) =>
        outer.left <= inner.left &&
        outer.top <= inner.top &&
        outer.right >= inner.right &&
        outer.bottom >= inner.bottom;

    /// Records the native views created, by id.
    Map<int, String> recordCreates(WidgetTester tester, List<int> disposed) {
      final created = <int, String>{};
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        (call) async {
          final args = call.arguments;
          if (call.method == 'create' && args is Map) {
            created[args['id'] as int] = args['viewType'] as String;
          }
          if (call.method == 'dispose') disposed.add(args as int);
          return null;
        },
      );
      return created;
    }

    testWidgets(
      'a native view inside a clip gets a native view covering the screen '
      'right before it while its route slides, reused, and gone at rest',
      (tester) async {
        final navigator = await pumpPage(tester, count: 2);
        final disposed = <int>[];
        final created = recordCreates(tester, disposed);
        push(navigator);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 50));

        final views = platformViews(tester);
        // The page under also places one after its content while the route
        // slides over it (#254): only one is placed right before a view.
        final sentinels = created.entries
            .where((e) => e.value == 'CNSliceSentinel')
            .map((e) => e.key)
            .where((id) {
              final i = views.indexWhere((v) => v.id == id);
              return i >= 0 &&
                  i + 1 < views.length &&
                  created[views[i + 1].id] == 'CupertinoNativeSwitch';
            })
            .toList();
        expect(sentinels, hasLength(1), reason: 'only the pushed view bridges');
        final at = views.indexWhere((v) => v.id == sentinels.single);
        expect(at, greaterThanOrEqualTo(0));
        // It covers the screen, though the switch sits in a clipping Stack.
        expect(covers(views[at].rect, screen(tester)), isTrue);
        // Right before the pushed switch.
        final next = views[at + 1];
        expect(created[next.id], 'CupertinoNativeSwitch');
        expect(
          tester
              .getRect(
                find.descendant(
                  of: find.byKey(pushedKey),
                  matching: find.byType(CNSwitch),
                ),
              )
              .overlaps(next.rect),
          isTrue,
        );

        // At rest the page under isn't painted: no sentinel.
        await settle(tester);
        expect(
          platformViews(tester).where((v) => v.id == sentinels.single),
          isEmpty,
        );

        // Mid-pop it is back, without being created again.
        navigator.currentState!.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          platformViews(tester).where((v) => v.id == sentinels.single),
          hasLength(1),
        );
        expect(
          created.values.where((t) => t == 'CNSliceSentinel'),
          hasLength(2),
          reason: 'the pushed view\'s, and the one after the page under',
        );

        // Gone with its view.
        await settle(tester);
        expect(disposed, contains(sentinels.single));
        await close(tester);
      },
      skip: skip,
    );

    testWidgets('no native view is added before the view over a single live '
        'view', (tester) async {
      final navigator = await pumpPage(tester, count: 1);
      final disposed = <int>[];
      final created = recordCreates(tester, disposed);
      push(navigator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 50));
      // Only the one the page under places after its content (#254): it
      // stays when the pushed view goes.
      final sentinels = [
        for (final e in created.entries)
          if (e.value == 'CNSliceSentinel') e.key,
      ];
      expect(sentinels, hasLength(1));
      await settle(tester);
      navigator.currentState!.pop();
      await settle(tester);
      expect(disposed, isNot(contains(sentinels.single)));
      await close(tester);
    }, skip: skip);
  });
}
