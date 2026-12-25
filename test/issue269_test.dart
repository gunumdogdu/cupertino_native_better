import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #269: hiding a page with a native control and showing it again could
/// leave an iOS app with an empty accessibility tree, before Flutter 3.50.3.
/// The control's `OverlayPortal` stayed shown, so its semantics node was sent
/// with nothing listing it, dropped by the engine, then listed again without
/// being sent (flutter/flutter#190357, flutter/flutter#194541).
void main() {
  final binding = _Binding();
  final skip = !(Platform.isMacOS || Platform.isIOS);

  void listen(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    final channels = [
      for (var id = 0; id < 80; id++)
        MethodChannel('CupertinoNativeSwitch_$id'),
    ];
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (_) async => null,
    );
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Widget nativeSwitch(String label) => CNSwitch(
    value: true,
    semanticLabel: label,
    autoHideOnModal: false,
    onChanged: (_) {},
  );

  /// Runs [body] with semantics on and expects every node an update lists
  /// to be one the engine has.
  void testTree(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final semantics = tester.ensureSemantics();
      listen(tester);
      binding.engine.reset();
      await body(tester);
      final missing = List.of(binding.engine.missing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      semantics.dispose();
      debugDefaultTargetPlatformOverride = null;
      expect(missing, isEmpty);
    }, skip: skip);
  }

  testTree('a tab with a control, hidden and shown again', (tester) async {
    final index = ValueNotifier(0);
    await tester.pumpWidget(CupertinoApp(home: _Tabs(index, nativeSwitch)));
    await settle(tester);
    for (final i in [1, 0, 1, 0]) {
      index.value = i;
      await settle(tester);
    }
  });

  testTree('the content under a scrim that blocks it, and back', (
    tester,
  ) async {
    // As a Drawer does: the page's own content is blocked, the overlay isn't.
    final open = ValueNotifier(false);
    await tester.pumpWidget(
      CupertinoApp(
        home: ValueListenableBuilder(
          valueListenable: open,
          builder: (_, isOpen, child) => Stack(
            children: [
              child!,
              if (isOpen)
                const BlockSemantics(child: Center(child: Text('Drawer'))),
            ],
          ),
          child: Column(children: [nativeSwitch('A'), const Text('Page')]),
        ),
      ),
    );
    await settle(tester);
    for (final value in [true, false]) {
      open.value = value;
      await settle(tester);
    }
  });

  Future<NavigatorState> pumpTwoControls(WidgetTester tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: Column(
          children: [nativeSwitch('A'), nativeSwitch('B'), const Text('Page')],
        ),
      ),
    );
    await settle(tester);
    return navigator.currentState!;
  }

  testTree('a dialog with a control fades in over two', (tester) async {
    final navigator = await pumpTwoControls(tester);
    showCupertinoDialog<void>(
      context: navigator.context,
      builder: (_) => Center(child: nativeSwitch('Dialog')),
    );
    await settle(tester);
    navigator.pop();
    await settle(tester);
  });

  testTree('a page with a control fades in over two', (tester) async {
    final navigator = await pumpTwoControls(tester);
    navigator.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => Center(child: nativeSwitch('Next')),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    await settle(tester);
    navigator.pop();
    await settle(tester);
  });

  testTree('a page slides in over a hidden tab with a control', (tester) async {
    final index = ValueNotifier(1);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: _Tabs(index, nativeSwitch)),
    );
    await settle(tester);
    navigator.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => Center(child: nativeSwitch('Next')),
      ),
    );
    await settle(tester);
    navigator.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 100));
    index.value = 0;
    await settle(tester);
  });

  for (final (name, overPage) in [('a page', false), ('a sheet', true)]) {
    testTree('a control far down $name is scrolled into view', (tester) async {
      // In a sheet over two controls its overlay draws all the time.
      final navigator = await pumpTwoControls(tester);
      final scroll = ScrollController();
      Widget content(BuildContext _) => SizedBox(
        height: 300,
        child: SingleChildScrollView(
          controller: scroll,
          child: Column(
            children: [
              const SizedBox(height: 3000),
              nativeSwitch('Far'),
              const SizedBox(height: 3000),
            ],
          ),
        ),
      );
      if (overPage) {
        showCupertinoModalPopup<void>(
          context: navigator.context,
          builder: content,
        );
      } else {
        navigator.push(CupertinoPageRoute<void>(builder: content));
      }
      await settle(tester);
      for (final offset in [2900.0, 0.0, 2900.0, 6000.0, 2900.0]) {
        scroll.jumpTo(offset);
        await settle(tester);
      }
      navigator.pop();
      await settle(tester);
    });
  }

  testWidgets('the overlay draws from the first frame of a sheet, and only '
      'while it is needed', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    final overlay = find.byWidgetPredicate(
      (widget) => '${widget.runtimeType}' == '_OverlayBridge',
    );
    final navigator = await pumpTwoControls(tester);
    expect(overlay, findsNothing);
    showCupertinoModalPopup<void>(
      context: navigator.context,
      builder: (_) => SizedBox(height: 300, child: nativeSwitch('Sheet')),
    );
    // One in the page, which a route covers, and one in the sheet, which
    // shows two controls under it.
    await tester.pump();
    for (var i = 0; i < 30; i++) {
      expect(overlay, findsNWidgets(2), reason: 'frame $i');
      await tester.pump(const Duration(milliseconds: 16));
    }
    navigator.pop();
    await settle(tester);
    await settle(tester);
    expect(overlay, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    debugDefaultTargetPlatformOverride = null;
  }, skip: skip);

  Finder overlaysOf(Finder control) => find.descendant(
    of: control,
    matching: find.byWidgetPredicate(
      (widget) => '${widget.runtimeType}' == '_OverlayBridge',
      skipOffstage: false,
    ),
    skipOffstage: false,
  );

  Finder control(String label) => find.byWidgetPredicate(
    (widget) => widget is CNSwitch && widget.semanticLabel == label,
    skipOffstage: false,
  );

  testTree('a control in a visible tab draws for one in a hidden tab', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: IndexedStack(
          index: 1,
          children: [nativeSwitch('Hidden'), nativeSwitch('Shown')],
        ),
      ),
    );
    await settle(tester);
    navigator.currentState!.push(
      CupertinoPageRoute<void>(builder: (_) => const Text('Next')),
    );
    await tester.pump();
    // The first one tracked draws in the first frame, the other from the
    // next one on.
    for (var i = 0; i < 10; i++) {
      final hidden = overlaysOf(control('Hidden')).evaluate().length;
      final shown = overlaysOf(control('Shown')).evaluate().length;
      expect((hidden, shown), i == 0 ? (1, 0) : (0, 1), reason: 'frame $i');
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
  });

  testTree('a control left out of the semantics tree draws all the same', (
    tester,
  ) async {
    final navigator = await pumpTwoControls(tester);
    showCupertinoModalPopup<void>(
      context: navigator.context,
      builder: (_) => ExcludeSemantics(
        child: SizedBox(height: 300, child: nativeSwitch('Excluded')),
      ),
    );
    await settle(tester);
    expect(overlaysOf(control('Excluded')), findsOneWidget);
  });

  testTree('the tab changes and changes back under a popover', (tester) async {
    // A route over the page that doesn't block it.
    final index = ValueNotifier(0);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: _Tabs(index, nativeSwitch)),
    );
    await settle(tester);
    navigator.currentState!.push(_Popover());
    await settle(tester);
    for (final i in [1, 0]) {
      index.value = i;
      await settle(tester);
    }
    navigator.currentState!.pop();
    await settle(tester);
  });
}

class _Tabs extends StatelessWidget {
  const _Tabs(this.index, this.control);

  final ValueNotifier<int> index;
  final Widget Function(String label) control;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: index,
    builder: (_, i, _) => IndexedStack(
      index: i,
      children: [
        Column(children: [control('Switch'), const Text('Page 1')]),
        const Text('Page 2'),
      ],
    ),
  );
}

/// A route that shows the page under it, without a barrier.
class _Popover extends PageRoute<void> {
  @override
  bool get opaque => false;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Iterable<OverlayEntry> createOverlayEntries() => [
    super.createOverlayEntries().last,
  ];

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => const Align(alignment: Alignment.bottomCenter, child: Text('Popover'));
}

/// Hands every semantics update to [engine].
class _Binding extends AutomatedTestWidgetsFlutterBinding {
  final engine = _Engine();

  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() => _Builder(engine);
}

/// The nodes the iOS engine holds: those of each update, minus the ones no
/// node leads to after it.
class _Engine {
  final Map<int, List<int>> _children = {};

  /// Nodes an update listed as a child that the engine doesn't have: it puts
  /// an empty root in their place.
  final List<int> missing = [];

  void reset() {
    _children.clear();
    missing.clear();
  }

  void update(Map<int, List<int>> nodes) {
    _children.addAll(nodes);
    for (final children in nodes.values) {
      missing.addAll(children.where((id) => !_children.containsKey(id)));
    }
    final reached = <int>{};
    void visit(int id) {
      if (reached.add(id)) _children[id]?.forEach(visit);
    }

    visit(0);
    _children.removeWhere((id, _) => !reached.contains(id));
  }
}

/// Reads the arguments by name: they differ between Flutter versions.
class _Builder implements ui.SemanticsUpdateBuilder {
  _Builder(this._engine);

  final _Engine _engine;
  final Map<int, List<int>> _nodes = {};

  @override
  ui.SemanticsUpdate build() {
    _engine.update(_nodes);
    return ui.SemanticsUpdateBuilder().build();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #updateNode) {
      final arguments = invocation.namedArguments;
      _nodes[arguments[#id] as int] = List.of(
        arguments[#childrenInTraversalOrder] as List<int>,
      );
    }
    return null;
  }
}
