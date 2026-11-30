import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #124, reopened: under a modal's barrier, a native view still took the
/// touches over it, so a tap on the barrier over a glass button set off its
/// press glow. The views now turn their touches off (`setInteractive`)
/// while a modal is above their route.
///
/// And the glow a fading dialog covers fades with the dialog
/// (`cutOpacity`), rather than being cut in the dialog's shape while the
/// dialog is still clear.
void main() {
  /// Every call to each native view's channel, by channel name, in order.
  final calls = <String, List<MethodCall>>{};

  /// The channel name of each native view created, in order.
  final created = <String>[];
  final navigator = GlobalKey<NavigatorState>();

  const prefixes = <String>['CupertinoNativeButton_', 'CupertinoNativeSwitch_'];

  void mockNative(WidgetTester tester, {TargetPlatform? platform}) {
    debugDefaultTargetPlatformOverride = platform ?? TargetPlatform.iOS;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final args = call.arguments as Map;
        created.add('${args['viewType']}_${args['id']}');
      }
      return null;
    });
    for (final prefix in prefixes) {
      for (var id = 0; id < 200; id++) {
        final name = '$prefix$id';
        messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
          (calls[name] ??= <MethodCall>[]).add(call);
          return null;
        });
      }
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (final prefix in prefixes) {
        for (var id = 0; id < 200; id++) {
          messenger.setMockMethodCallHandler(MethodChannel('$prefix$id'), null);
        }
      }
    });
  }

  /// The `interactive` values sent to [name], in order.
  List<bool> interactive(String name) => <bool>[
    for (final call in calls[name] ?? const <MethodCall>[])
      if (call.method == 'setInteractive')
        (call.arguments as Map)['interactive'] as bool,
  ];

  /// The arguments of each `setTransitioning` call to [name], in order.
  List<Map<Object?, Object?>> transitions(String name) =>
      <Map<Object?, Object?>>[
        for (final call in calls[name] ?? const <MethodCall>[])
          if (call.method == 'setTransitioning') call.arguments as Map,
      ];

  /// The channel of the native views created with [viewType], in order.
  List<String> channelsOf(String viewType) => <String>[
    for (final name in created)
      if (name.startsWith('${viewType}_')) name,
  ];

  /// A page with a glass button and a switch at the top, out of the
  /// dialog's way, and one more button in the middle, near it.
  Future<void> pumpHost(WidgetTester tester, {Widget? middle}) async {
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        navigatorObservers: <NavigatorObserver>[CNTabBarRouteObserver()],
        home: CupertinoPageScaffold(
          child: Stack(
            children: <Widget>[
              Align(
                alignment: Alignment.topCenter,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: CNButton.icon(
                        icon: const CNSymbol('plus'),
                        onPressed: () {},
                      ),
                    ),
                    CNSwitch(value: true, onChanged: (_) {}),
                  ],
                ),
              ),
              ?middle,
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  }

  setUp(() {
    calls.clear();
    created.clear();
  });

  testWidgets(
    'views under a dialog stop taking touches until it is gone, also with '
    'the default autoHideOnModal',
    (tester) async {
      mockNative(tester);
      await pumpHost(tester);
      final button = channelsOf('CupertinoNativeButton').single;
      final toggle = channelsOf('CupertinoNativeSwitch').single;
      expect(interactive(button), isEmpty, reason: 'a new view takes touches');
      expect(interactive(toggle), isEmpty);

      showCupertinoDialog<void>(
        context: navigator.currentContext!,
        builder: (_) => const CupertinoAlertDialog(title: Text('Dialog')),
      );
      await tester.pumpAndSettle();
      expect(interactive(button), <bool>[false]);
      expect(interactive(toggle), <bool>[false]);

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(interactive(button), <bool>[false, true]);
      expect(interactive(toggle), <bool>[false, true]);
      await finish(tester);
    },
  );

  testWidgets('a view inside the dialog keeps taking touches', (tester) async {
    mockNative(tester);
    await pumpHost(tester);
    showCupertinoDialog<void>(
      context: navigator.currentContext!,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Dialog'),
        content: CNSwitch(value: false, onChanged: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    final switches = channelsOf('CupertinoNativeSwitch');
    expect(switches, hasLength(2), reason: 'on the page, then in the dialog');
    expect(interactive(switches.first), <bool>[false]);
    expect(interactive(switches.last), isEmpty);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await finish(tester);
  });

  testWidgets('nothing is sent on macOS', (tester) async {
    mockNative(tester, platform: TargetPlatform.macOS);
    await pumpHost(tester);
    showCupertinoDialog<void>(
      context: navigator.currentContext!,
      builder: (_) => const CupertinoAlertDialog(title: Text('Dialog')),
    );
    await tester.pumpAndSettle();
    for (final name in calls.keys) {
      expect(interactive(name), isEmpty, reason: name);
    }
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await finish(tester);
  });

  testWidgets(
    'the glow a fading dialog covers fades with it; under a sheet it is cut',
    (tester) async {
      mockNative(tester);
      // A glass button in the middle, where the dialog comes.
      await pumpHost(
        tester,
        middle: Center(
          child: SizedBox(
            width: 44,
            height: 44,
            child: CNButton.icon(
              icon: const CNSymbol('minus'),
              autoHideOnModal: false,
              config: const CNButtonConfig(style: CNButtonStyle.glass),
              onPressed: () {},
            ),
          ),
        ),
      );
      final middle = channelsOf('CupertinoNativeButton').last;
      calls[middle]?.clear();

      showCupertinoDialog<void>(
        context: navigator.currentContext!,
        builder: (_) => const CupertinoAlertDialog(title: Text('Dialog')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 60));
      final fading = transitions(middle).where((a) => a['cuts'] != null);
      expect(fading, isNotEmpty, reason: 'the dialog covers part of the glow');
      final opacities = <double>[
        for (final a in fading) (a['cutOpacity'] as double?) ?? 1,
      ];
      expect(opacities.first, lessThan(1), reason: 'not cut at once');
      for (var i = 1; i < opacities.length; i++) {
        expect(opacities[i], greaterThanOrEqualTo(opacities[i - 1]));
      }

      await tester.pumpAndSettle();
      final rest = transitions(middle).last;
      expect(rest['cuts'], isNotNull);
      expect(rest['cutOpacity'], isNull, reason: 'fully cut once it is in');

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      calls[middle]!.clear();

      showCupertinoModalPopup<void>(
        context: navigator.currentContext!,
        builder: (_) => Container(height: 330, color: const Color(0xFFFFFFFF)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      final sheet = transitions(middle).where((a) => a['cuts'] != null);
      expect(sheet, isNotEmpty, reason: 'the sheet covers part of the glow');
      for (final a in sheet) {
        expect(a['cutOpacity'], isNull, reason: 'a sheet comes in opaque');
      }
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      await finish(tester);
    },
    skip: !PlatformVersion.shouldUseNativeGlass,
  );
}
