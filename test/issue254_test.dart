import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #254: while a page is pushed over a page with native views, what the
/// pushed page paints before its first native view was dark (Flutter 3.47).
///
/// The page under bridged too while the route over it slid in, which only
/// cut the base layer out from under the pushed page. In Flutter 3.47 the
/// content painted after a native view inside a rounded clip is drawn from
/// the base layer outside that clip, so the pushed page's photo and title,
/// and the page under's own cards, went missing.
///
/// Now a route doesn't bridge while only a route over it moves, and while a
/// route over it shows, one of its views places an empty native view that
/// covers the screen after the route's content: what the route over it
/// paints is then measured on its own, as after a view without a rounded
/// clip, and all of it is painted above the native views under it.
void main() {
  final skip = !(Platform.isMacOS || Platform.isIOS);
  const bridgePaint = Color(0x01000000);
  const underKey = Key('under');
  const pushedKey = Key('pushed');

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

  /// Records the native views created, by id, and those disposed.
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Widget nativeSwitch() =>
      CNSwitch(value: true, autoHideOnModal: false, onChanged: (_) {});

  /// A page with two live switches, each in a card with rounded corners.
  Future<GlobalKey<NavigatorState>> pumpPage(WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        navigatorObservers: [CNTabBarRouteObserver()],
        home: CupertinoPageScaffold(
          key: underKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 2; i++)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ColoredBox(
                    color: const Color(0xFF2C2C2E),
                    child: Center(child: nativeSwitch()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await settle(tester);
    return navigator;
  }

  /// Pushes an opaque page: a photo first, then two switches.
  void push(GlobalKey<NavigatorState> navigator) {
    navigator.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => CupertinoPageScaffold(
          key: pushedKey,
          child: Column(
            children: [
              Container(height: 200, color: const Color(0xFFFF8A00)),
              nativeSwitch(),
              nativeSwitch(),
            ],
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

  Finder bridgesIn(Key page) => find.descendant(
    of: find.byKey(page, skipOffstage: false),
    matching: find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_SliceBridge',
      skipOffstage: false,
    ),
    skipOffstage: false,
  );

  /// The draws a page's views place in its route's overlay.
  Finder overlaysIn(Key page) => find.descendant(
    of: find.byKey(page, skipOffstage: false),
    matching: find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_OverlayBridge',
      skipOffstage: false,
    ),
    skipOffstage: false,
  );

  /// The rect [ro] draws for the hairline, in its own coordinates.
  Rect? hairlineIn(RenderObject ro) {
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

  bool draws(RenderObject? ro) =>
      ((paints..rect(color: bridgePaint, style: PaintingStyle.stroke))
              as Matcher)
          .matches(ro, <dynamic, dynamic>{});

  /// The native views in the scene created before [created] started
  /// recording: the page under's.
  Set<int> earlier(WidgetTester tester, Map<int, String> created) => {
    for (final v in platformViews(tester))
      if (!created.containsKey(v.id)) v.id,
  };

  /// The switches created since [created] started recording: the pushed
  /// page's.
  Set<int> recordedSwitches(Map<int, String> created) => {
    for (final e in created.entries)
      if (e.value == 'CupertinoNativeSwitch') e.key,
  };

  bool coversScreen(WidgetTester tester, Rect rect) {
    final s = screen(tester);
    return rect.left < s.left &&
        rect.top < s.top &&
        rect.right > s.right &&
        rect.bottom > s.bottom;
  }

  /// The sentinels created that cover the screen and are placed after a
  /// route's content: right after the views of the page under (created
  /// before [created] started recording), or after everything. Those the
  /// pushed views bridge with come after the first and before their views.
  List<({int id, Rect rect})> routeSentinels(
    WidgetTester tester,
    Map<int, String> created,
  ) {
    final views = platformViews(tester);
    return [
      for (var i = 0; i < views.length; i++)
        if (created[views[i].id] == 'CNSliceSentinel' &&
            coversScreen(tester, views[i].rect) &&
            ((i > 0 && !created.containsKey(views[i - 1].id)) ||
                i == views.length - 1))
          views[i],
    ];
  }

  testWidgets(
    'the views of a page under a pushed route do not bridge while it slides '
    'over them',
    (tester) async {
      final navigator = await pumpPage(tester);
      final created = recordCreates(tester, <int>[]);
      push(navigator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // Two live views in other routes each way: the pushed views bridge,
      // those under it don't.
      for (final e in bridgesIn(pushedKey).evaluate()) {
        expect(draws(e.renderObject), isTrue);
      }
      expect(bridgesIn(underKey).evaluate(), hasLength(2));
      for (final e in bridgesIn(underKey).evaluate()) {
        expect(draws(e.renderObject), isFalse);
      }
      // No sentinel covering the screen before the views under it either.
      final under = earlier(tester, created);
      expect(under, hasLength(2));
      final views = platformViews(tester);
      for (var i = 1; i < views.length; i++) {
        if (!under.contains(views[i].id)) continue;
        final before = views[i - 1];
        expect(
          before.rect.width > screen(tester).width &&
              before.rect.height > screen(tester).height,
          isFalse,
        );
      }
      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'one empty native view covering the screen goes after the page under '
    'and before the pushed page while it slides in',
    (tester) async {
      final navigator = await pumpPage(tester);
      final created = recordCreates(tester, <int>[]);
      push(navigator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 50));

      final sentinels = routeSentinels(tester, created);
      expect(sentinels, hasLength(1), reason: 'one per route, not per view');
      final views = platformViews(tester);
      final at = views.indexWhere((v) => v.id == sentinels.single.id);
      final under = earlier(tester, created);
      final pushed = recordedSwitches(created);
      expect(under, hasLength(2));
      expect(pushed, hasLength(2));
      // After every view of the page under, before every view of the pushed
      // page (and the sentinels the pushed views bridge with).
      for (var i = 0; i < views.length; i++) {
        if (under.contains(views[i].id)) expect(i, lessThan(at));
        if (pushed.contains(views[i].id)) expect(i, greaterThan(at));
      }
      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'the hairline follows it, so what the pushed page paints before its '
    'views has one overlay over every native view under it',
    (tester) async {
      final navigator = await pumpPage(tester);
      // Nothing over the page: no draw after it.
      expect(overlaysIn(underKey).evaluate(), hasLength(2));
      for (final e in overlaysIn(underKey).evaluate()) {
        expect(draws(e.renderObject), isFalse);
      }
      final created = recordCreates(tester, <int>[]);
      push(navigator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // One of the two views places the empty native view and the hairline.
      final drawing = overlaysIn(
        underKey,
      ).evaluate().where((e) => draws(e.renderObject)).toList();
      expect(drawing, hasLength(1));
      // Both cover the screen.
      final box = drawing.single.renderObject! as RenderBox;
      final hairline = MatrixUtils.transformRect(
        box.getTransformTo(null),
        hairlineIn(box)!,
      );
      expect(coversScreen(tester, hairline), isTrue);
      expect(
        coversScreen(tester, routeSentinels(tester, created).single.rect),
        isTrue,
      );
      await settle(tester);
      navigator.currentState!.pop();
      await settle(tester);
      for (final e in overlaysIn(underKey).evaluate()) {
        expect(draws(e.renderObject), isFalse);
      }
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'it is gone while the pushed page covers the screen, back mid-pop, '
    'gone after, and created once',
    (tester) async {
      final navigator = await pumpPage(tester);
      final disposed = <int>[];
      final created = recordCreates(tester, disposed);
      push(navigator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final id = routeSentinels(tester, created).single.id;

      // At rest the page under isn't painted.
      await settle(tester);
      expect(platformViews(tester).where((v) => v.id == id), isEmpty);

      // Mid-pop the pushed page slides off it.
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(routeSentinels(tester, created).map((v) => v.id), [id]);

      // Nothing over the page any more.
      await settle(tester);
      expect(platformViews(tester).where((v) => v.id == id), isEmpty);
      expect(disposed, isNot(contains(id)), reason: 'kept with its view');

      // Pushed again: the same one.
      push(navigator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(routeSentinels(tester, created).map((v) => v.id), [id]);
      // The pushed page, popping, places none after itself.
      await settle(tester);
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(routeSentinels(tester, created).map((v) => v.id), [id]);
      await settle(tester);

      // One for the page under, one before each pushed view per push: never
      // one after the pushed page.
      final routeOnes = created.entries.where(
        (e) => e.value == 'CNSliceSentinel',
      );
      expect(routeOnes.length, 1 + 2 * 2);

      // Gone with the page.
      await close(tester);
      expect(disposed, contains(id));
    },
    skip: skip,
  );

  testWidgets('it stays while a dialog is up over the page', (tester) async {
    final navigator = await pumpPage(tester);
    final created = recordCreates(tester, <int>[]);
    showCupertinoDialog<void>(
      context: navigator.currentContext!,
      builder: (_) => const CupertinoAlertDialog(title: Text('Dialog')),
    );
    await settle(tester);
    final sentinels = routeSentinels(tester, created);
    expect(sentinels, hasLength(1));
    final views = platformViews(tester);
    final at = views.indexWhere((v) => v.id == sentinels.single.id);
    final under = earlier(tester, created);
    expect(under, hasLength(2));
    for (final id in under) {
      expect(views.indexWhere((v) => v.id == id), lessThan(at));
    }
    navigator.currentState!.pop();
    await settle(tester);
    expect(routeSentinels(tester, created), isEmpty);
    await close(tester);
  }, skip: skip);
}
