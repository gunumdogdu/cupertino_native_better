import 'package:cupertino_native_better/components/context_menu.dart'
    show debugContextMenuDetailDelay;
import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #209: `CNContextMenu.previewBuilder` lifts a different widget than the
/// child, built off screen when a finger goes down and sent to the native
/// view as a picture with its size (`setDetailPreview`).
void main() {
  late List<MethodCall> calls;

  setUp(() => calls = <MethodCall>[]);

  void listen(WidgetTester tester) {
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
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 20; id++) {
        messenger.setMockMethodCallHandler(
          MethodChannel('CNContextMenuPreview_$id'),
          null,
        );
      }
    });
  }

  Map<Object?, Object?> creationParams() {
    final create = calls.lastWhere((c) => c.method == 'create');
    final bytes = (create.arguments as Map)['params'] as Uint8List;
    return const StandardMessageCodec().decodeMessage(
          ByteData.sublistView(bytes),
        )
        as Map<Object?, Object?>;
  }

  int viewId() =>
      ((calls.lastWhere((c) => c.method == 'create').arguments as Map)['id']
              as num)
          .toInt();

  List<MethodCall> named(String method) =>
      calls.where((c) => c.method == method).toList();

  Future<void> fromNative(
    WidgetTester tester,
    String method, [
    Object? args,
  ]) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'CNContextMenuPreview_${viewId()}',
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
      (_) {},
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tearDownView(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    debugDefaultTargetPlatformOverride = null;
  }

  const childKey = Key('child');
  const detailKey = Key('detail');

  Future<void> pumpMenu(
    WidgetTester tester, {
    WidgetBuilder? previewBuilder,
    Size? previewSize,
    EdgeInsets padding = EdgeInsets.zero,
    VoidCallback? onChildTap,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(padding: padding, viewPadding: padding),
        child: CupertinoApp(
          home: Center(
            child: SizedBox(
              width: 300,
              height: 120,
              child: CNContextMenu(
                showsPreview: true,
                previewBuilder: previewBuilder,
                previewSize: previewSize,
                items: const [CNPopupMenuItem(label: 'Copy')],
                onSelected: (_) {},
                child: GestureDetector(
                  onTap: onChildTap,
                  child: const ColoredBox(
                    key: childKey,
                    color: Color(0xFF5856D6),
                    child: Text('Tile'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  /// Lets the off-screen widget be drawn, encoded and sent: each step
  /// finishes in real time and goes on in the test's zone.
  /// Stops early once [until] holds.
  Future<void> drain(WidgetTester tester, {bool Function()? until}) async {
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      if (until?.call() ?? false) return;
    }
  }

  /// A finger down on the tile, held while the off-screen widget is built,
  /// drawn and sent.
  Future<TestGesture> press(WidgetTester tester) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(childKey)),
    );
    await tester.pump();
    final sent = named('setDetailPreview').length;
    await drain(tester, until: () => named('setDetailPreview').length > sent);
    return gesture;
  }

  testWidgets('the child keeps the constraints it gets without a preview', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await pumpMenu(tester);
    // A stack's loose constraints let it shrink to the text before.
    expect(tester.getSize(find.byKey(childKey)), const Size(300, 120));
    await tearDownView(tester);
  });

  testWidgets('without a builder nothing else is built or sent', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await pumpMenu(tester);
    expect(creationParams()['usesDetailPreview'], isFalse);
    final gesture = await press(tester);
    expect(named('setDetailPreview'), isEmpty);
    await gesture.cancel();
    await tearDownView(tester);
  });

  testWidgets(
    'a finger down builds the widget off screen and sends it with its size',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      listen(tester);
      await pumpMenu(
        tester,
        // Fills the width it may take, as a detail card does.
        previewBuilder: (_) => Container(
          key: detailKey,
          height: 240,
          color: const Color(0xFF1C1C3A),
        ),
      );
      expect(creationParams()['usesDetailPreview'], isTrue);
      expect(find.byKey(detailKey), findsNothing, reason: 'built on demand');

      final gesture = await press(tester);
      expect(find.byKey(detailKey), findsOneWidget);
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      // Off screen, past the right edge.
      expect(
        tester.getTopLeft(find.byKey(detailKey)).dx,
        greaterThan(screen.width),
      );
      final sent = named('setDetailPreview');
      expect(sent, isNotEmpty);
      final args = sent.last.arguments as Map;
      expect(args['width'], screen.width - 32, reason: '16 on each side');
      expect(args['height'], 240.0);
      // Raw pixels, which the native side reads without decoding (#213).
      final ratio = tester.view.devicePixelRatio;
      expect(args['pixelWidth'], ((screen.width - 32) * ratio).round());
      expect(args['pixelHeight'], (240 * ratio).round());
      expect(
        (args['rgba'] as Uint8List).length,
        (args['pixelWidth'] as int) * (args['pixelHeight'] as int) * 4,
      );

      // The menu opens and closes: the widget comes down.
      await gesture.up();
      await fromNative(tester, 'opened');
      await fromNative(tester, 'closed');
      await tester.pump();
      expect(find.byKey(detailKey), findsNothing);
      await tearDownView(tester);
    },
  );

  testWidgets('previewSize sets the size', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await pumpMenu(
      tester,
      previewSize: const Size(300, 380),
      previewBuilder: (_) =>
          const ColoredBox(key: detailKey, color: Color(0xFF0B3B40)),
    );
    final gesture = await press(tester);
    expect(tester.getSize(find.byKey(detailKey)), const Size(300, 380));
    final args = named('setDetailPreview').last.arguments as Map;
    expect(args['width'], 300.0);
    expect(args['height'], 380.0);
    await gesture.cancel();
    await tearDownView(tester);
  });

  testWidgets('the widget gets no safe-area padding', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    EdgeInsets? seen;
    await pumpMenu(
      tester,
      padding: const EdgeInsets.only(top: 62, bottom: 34),
      previewBuilder: (context) {
        seen = MediaQuery.paddingOf(context);
        return const SizedBox(key: detailKey, height: 100);
      },
    );
    final gesture = await press(tester);
    expect(seen, EdgeInsets.zero);
    await gesture.cancel();
    await tearDownView(tester);
  });

  testWidgets('a repaint while the menu is up is sent again', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    final color = ValueNotifier<Color>(const Color(0xFF3A3A3C));
    await pumpMenu(
      tester,
      previewBuilder: (_) => ValueListenableBuilder<Color>(
        valueListenable: color,
        builder: (_, c, _) => Container(key: detailKey, height: 200, color: c),
      ),
    );
    final gesture = await press(tester);
    await gesture.up();
    await fromNative(tester, 'opened');
    final before = named('setDetailPreview').length;
    expect(before, greaterThan(0));
    color.value = const Color(0xFF7A3E00);
    await tester.pump();
    await drain(tester, until: () => named('setDetailPreview').length > before);
    expect(named('setDetailPreview').length, greaterThan(before));
    await fromNative(tester, 'closed');
    await tearDownView(tester);
  });

  testWidgets('a tap on a tile that takes taps takes the widget down', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    var taps = 0;
    await pumpMenu(
      tester,
      onChildTap: () => taps++,
      previewBuilder: (_) => const SizedBox(key: detailKey, height: 100),
    );
    final gesture = await press(tester);
    expect(find.byKey(detailKey), findsOneWidget);
    // The long press is cancelled, the tile gets the tap.
    await gesture.up();
    await tester.pump();
    expect(find.byKey(detailKey), findsNothing);
    expect(taps, 1);
    await tearDownView(tester);
  });

  testWidgets('a press that opens no menu takes the widget down after 2 s', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await pumpMenu(
      tester,
      previewBuilder: (_) => const SizedBox(key: detailKey, height: 100),
    );
    // No tap handler: the native view's gesture team wins at once, so the
    // long press is never cancelled; the time-out takes it down.
    final gesture = await press(tester);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.byKey(detailKey), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byKey(detailKey), findsNothing);
    await tearDownView(tester);
  });

  testWidgets('a menu that opens keeps the widget up past 2 s', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await pumpMenu(
      tester,
      previewBuilder: (_) => const SizedBox(key: detailKey, height: 100),
    );
    final gesture = await press(tester);
    await fromNative(tester, 'opened');
    await gesture.up();
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(detailKey), findsOneWidget);
    await fromNative(tester, 'closed');
    await tester.pump();
    expect(find.byKey(detailKey), findsNothing);
    await tearDownView(tester);
  });

  testWidgets('adding or removing the builder tells the native view', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await pumpMenu(tester);
    await pumpMenu(tester, previewBuilder: (_) => const SizedBox(height: 10));
    await pumpMenu(tester);
    expect(
      named('create'),
      hasLength(1),
      reason: 'the native view is not created again',
    );
    expect(
      named(
        'setUsesDetailPreview',
      ).map((c) => (c.arguments as Map)['enabled']).toList(),
      [true, false],
    );
    await tearDownView(tester);
  });

  group('#213', () {
    tearDown(() => debugContextMenuDetailDelay = null);

    testWidgets('the child is sent as raw pixels too', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      listen(tester);
      await pumpMenu(
        tester,
        previewBuilder: (_) => const SizedBox(
          width: 200,
          height: 200,
          child: ColoredBox(color: Color(0xFF0B3B40)),
        ),
      );
      final gesture = await press(tester);
      final args = named('setPreview').last.arguments as Map;
      final ratio = tester.view.devicePixelRatio;
      expect(args['pixelWidth'], (300 * ratio).round());
      expect(args['pixelHeight'], (120 * ratio).round());
      expect(
        (args['rgba'] as Uint8List).length,
        (args['pixelWidth'] as int) * (args['pixelHeight'] as int) * 4,
      );
      await gesture.cancel();
      await tearDownView(tester);
    });

    testWidgets(
      'a picture drawn after the menu closed is not sent, so the next press '
      "doesn't start with it",
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        listen(tester);
        debugContextMenuDetailDelay = const Duration(milliseconds: 300);
        await pumpMenu(
          tester,
          previewBuilder: (_) => const SizedBox(
            key: detailKey,
            width: 200,
            height: 200,
            child: ColoredBox(color: Color(0xFF0B3B40)),
          ),
        );
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(childKey)),
        );
        await tester.pump();
        expect(find.byKey(detailKey), findsOneWidget);
        // Drawn and encoded (real time), then held back (the test's time).
        for (var i = 0; i < 15; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
        // The menu opens and closes before the picture is through.
        await fromNative(tester, 'opened');
        await gesture.up();
        await fromNative(tester, 'closed');
        await tester.pump(const Duration(milliseconds: 400));
        await drain(tester);
        expect(named('setDetailPreview'), isEmpty);
        await tearDownView(tester);
      },
    );
  });
}
