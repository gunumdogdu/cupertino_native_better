import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/slice_bridge.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #256: on Flutter 3.47, what a pushed page paints after a card with a
/// native view in it (its title, its tabs) was dark while it slid in.
///
/// That engine draws what follows a native view inside a rounded clip above
/// the native views only inside the clip, and in the base layer outside it.
/// The empty native view placed after the page under (#254) cut the whole
/// base layer out, so the rest of the pushed page wasn't painted.
///
/// Now, on that engine, while a route shows the routes under it, a view
/// inside a rounded clip places an empty native view that covers the screen
/// right after the clip, outside it: what follows is painted after a native
/// view without a rounded clip, in an overlay.
void main() {
  final skip = !(Platform.isMacOS || Platform.isIOS);
  const pushedKey = Key('pushed');
  const dialogKey = Key('dialog');

  void listen(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    for (var id = 0; id < 60; id++) {
      messenger.setMockMethodCallHandler(
        MethodChannel('CupertinoNativeSwitch_$id'),
        (_) async => null,
      );
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 60; id++) {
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

  Widget card(Widget child) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: ColoredBox(
      color: const Color(0xFF2C3E70),
      child: Center(child: child),
    ),
  );

  /// A page with two live switches, each in a card with rounded corners,
  /// with the native views created and disposed from then on.
  Future<
    ({
      GlobalKey<NavigatorState> navigator,
      Map<int, String> created,
      List<int> disposed,
    })
  >
  pumpPage(WidgetTester tester, {required bool engine347}) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    CNSliceBridge.debugRoundedClipEngineOverride = engine347;
    listen(tester);
    final disposed = <int>[];
    final created = recordCreates(tester, disposed);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: CupertinoPageScaffold(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 2; i++) card(nativeSwitch())],
          ),
        ),
      ),
    );
    await settle(tester);
    return (navigator: navigator, created: created, disposed: disposed);
  }

  /// Pushes an opaque page: a photo, then [middle], then a title.
  void push(GlobalKey<NavigatorState> navigator, Widget middle) {
    navigator.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => CupertinoPageScaffold(
          key: pushedKey,
          child: Column(
            children: [
              Container(height: 200, color: const Color(0xFFFF8A00)),
              middle,
              Container(height: 120, color: const Color(0xFF0A84FF)),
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
    CNSliceBridge.debugRoundedClipEngineOverride = null;
  }

  /// Mid-way through a route's move, after the empty views had time to be
  /// created.
  Future<void> midway(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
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

  bool isRoundedClip(Layer layer) =>
      layer is ClipRRectLayer ||
      layer is ClipRSuperellipseLayer ||
      layer is ClipPathLayer;

  Set<int> viewsIn(ContainerLayer layer) {
    final ids = <int>{};
    for (
      var child = layer.firstChild;
      child != null;
      child = child.nextSibling
    ) {
      if (child is PlatformViewLayer) ids.add(child.viewId);
      if (child is ContainerLayer) ids.addAll(viewsIn(child));
    }
    return ids;
  }

  /// The rounded clips in the scene with a native view in them, outermost
  /// first, each with the layer right after it.
  List<({Set<int> inside, Layer? next})> roundedClips(WidgetTester tester) {
    final out = <({Set<int> inside, Layer? next})>[];
    void walk(Layer? layer) {
      for (var child = layer; child != null; child = child.nextSibling) {
        if (child is ContainerLayer) {
          if (isRoundedClip(child)) {
            final inside = viewsIn(child);
            if (inside.isNotEmpty) {
              out.add((inside: inside, next: child.nextSibling));
            }
          }
          walk(child.firstChild);
        }
      }
    }

    walk(tester.binding.renderViews.first.debugLayer);
    return out;
  }

  Rect screen(WidgetTester tester) =>
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

  bool coversScreen(WidgetTester tester, Rect rect) {
    final s = screen(tester);
    return rect.left < s.left &&
        rect.top < s.top &&
        rect.right > s.right &&
        rect.bottom > s.bottom;
  }

  /// The switches in [created] that aren't in [before].
  Set<int> switchesSince(Map<int, String> created, Set<int> before) => {
    for (final e in created.entries)
      if (e.value == 'CupertinoNativeSwitch' && !before.contains(e.key)) e.key,
  };

  /// The empty native views in [created].
  Set<int> sentinels(Map<int, String> created) => {
    for (final e in created.entries)
      if (e.value == 'CNSliceSentinel') e.key,
  };

  /// The empty native views right after a rounded clip around one of
  /// [views], covering the screen.
  List<int> exitsAfter(
    WidgetTester tester,
    Map<int, String> created,
    Set<int> views,
  ) {
    final rects = {for (final v in platformViews(tester)) v.id: v.rect};
    return [
      for (final clip in roundedClips(tester))
        if (clip.inside.any(views.contains))
          if (clip.next case final PlatformViewLayer next)
            if (created[next.viewId] == 'CNSliceSentinel' &&
                coversScreen(tester, rects[next.viewId]!))
              next.viewId,
    ];
  }

  testWidgets(
    'on Flutter 3.47 an empty native view covering the screen goes right '
    'after a card with a native view in the pushed page while it slides in',
    (tester) async {
      final page = await pumpPage(tester, engine347: true);
      final before = page.created.keys.toSet();
      expect(sentinels(page.created), hasLength(4), reason: 'kept ready');
      push(page.navigator, card(nativeSwitch()));
      await midway(tester);
      final pushed = switchesSince(page.created, before);
      expect(pushed, hasLength(1));
      final exits = exitsAfter(tester, page.created, pushed);
      expect(exits, hasLength(1));
      expect(before, contains(exits.single), reason: 'one kept ready');
      // Not after the cards of the page under: what follows those is that
      // page's own content, measured as before.
      final under = {
        for (final v in platformViews(tester))
          if (page.created[v.id] == 'CupertinoNativeSwitch' &&
              before.contains(v.id))
            v.id,
      };
      expect(under, hasLength(2));
      expect(exitsAfter(tester, page.created, under), isEmpty);
      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'none on Flutter 3.50, none at rest, back mid-pop, kept ready again '
    'and disposed with the last native view',
    (tester) async {
      var page = await pumpPage(tester, engine347: false);
      var before = page.created.keys.toSet();
      push(page.navigator, card(nativeSwitch()));
      await midway(tester);
      expect(
        exitsAfter(tester, page.created, switchesSince(page.created, before)),
        isEmpty,
        reason: 'Flutter 3.50 draws what follows a rounded clip in overlays',
      );
      // The page under's route sentinel and the pushed view's own one: none
      // kept ready.
      expect(sentinels(page.created), hasLength(2));
      await settle(tester);
      await close(tester);

      page = await pumpPage(tester, engine347: true);
      before = page.created.keys.toSet();
      push(page.navigator, card(nativeSwitch()));
      await midway(tester);
      final pushed = switchesSince(page.created, before);
      final exit = exitsAfter(tester, page.created, pushed).single;

      // At rest the page under isn't painted: nothing to close.
      await settle(tester);
      expect(platformViews(tester).where((v) => v.id == exit), isEmpty);

      // Mid-pop the page under shows again.
      page.navigator.currentState!.pop();
      await midway(tester);
      expect(exitsAfter(tester, page.created, pushed), [exit]);
      await settle(tester);
      expect(page.disposed, isNot(contains(exit)), reason: 'kept ready');

      // The next push takes one kept ready too.
      before = page.created.keys.toSet();
      push(page.navigator, card(nativeSwitch()));
      await midway(tester);
      final again = exitsAfter(
        tester,
        page.created,
        switchesSince(page.created, before),
      ).single;
      expect(before, contains(again));
      await settle(tester);
      await close(tester);
      expect(
        page.disposed,
        containsAll(sentinels(page.created)),
        reason: 'all gone with the last native view',
      );
    },
    skip: skip,
  );

  testWidgets(
    'one per clip with two native views in it, one after each nested clip, '
    'and after a circle',
    (tester) async {
      final page = await pumpPage(tester, engine347: true);
      final before = page.created.keys.toSet();
      push(
        page.navigator,
        Column(
          children: [
            card(Row(children: [nativeSwitch(), nativeSwitch()])),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: card(nativeSwitch()),
              ),
            ),
            ClipOval(child: nativeSwitch()),
          ],
        ),
      );
      await midway(tester);
      final pushed = switchesSince(page.created, before);
      expect(pushed, hasLength(4));
      final clips = [
        for (final clip in roundedClips(tester))
          if (clip.inside.any(pushed.contains)) clip,
      ];
      // The shared card, the outer and inner nested clips, the circle.
      expect(clips, hasLength(4));
      for (final clip in clips) {
        final next = clip.next;
        expect(next, isA<PlatformViewLayer>());
        expect(
          page.created[(next! as PlatformViewLayer).viewId],
          'CNSliceSentinel',
        );
      }
      final exits = exitsAfter(tester, page.created, pushed);
      expect(exits.toSet(), hasLength(4), reason: 'one native view each');
      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'still there after the clip is painted again without the native view',
    (tester) async {
      final page = await pumpPage(tester, engine347: true);
      final before = page.created.keys.toSet();
      final tint = ValueNotifier<Color>(const Color(0xFF2C3E70));
      addTearDown(tint.dispose);
      push(
        page.navigator,
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned.fill(
                child: ValueListenableBuilder<Color>(
                  valueListenable: tint,
                  builder: (_, color, _) => ColoredBox(color: color),
                ),
              ),
              // The native view paints on its own: the clip around it can
              // be painted again without it.
              Center(child: RepaintBoundary(child: nativeSwitch())),
            ],
          ),
        ),
      );
      await midway(tester);
      final pushed = switchesSince(page.created, before);
      final exit = exitsAfter(tester, page.created, pushed).single;
      tint.value = const Color(0xFF7A4A1E);
      await tester.pump(const Duration(milliseconds: 16));
      expect(exitsAfter(tester, page.created, pushed), [exit]);
      await settle(tester);
      await close(tester);
    },
    skip: skip,
  );

  testWidgets(
    'while a dialog with a native view in a rounded clip is up over the page',
    (tester) async {
      final page = await pumpPage(tester, engine347: true);
      final before = page.created.keys.toSet();
      showCupertinoDialog<void>(
        context: page.navigator.currentContext!,
        builder: (_) => Center(
          key: dialogKey,
          child: SizedBox(
            width: 280,
            height: 200,
            child: Column(
              children: [
                card(nativeSwitch()),
                Container(height: 60, color: const Color(0xFF0A84FF)),
              ],
            ),
          ),
        ),
      );
      await settle(tester);
      final views = switchesSince(page.created, before);
      expect(exitsAfter(tester, page.created, views), hasLength(1));
      Navigator.of(tester.element(find.byKey(dialogKey))).pop();
      await settle(tester);
      expect(exitsAfter(tester, page.created, views), isEmpty);
      await close(tester);
    },
    skip: skip,
  );
}
