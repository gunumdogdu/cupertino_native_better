import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #227: `CNTabRail.showsLabelsWhilePressed`. The native-path tests run on a
/// macOS 26+ host with the target platform set to iOS.
void main() {
  final skip = !(Platform.isMacOS || Platform.isIOS);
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
      messenger.setMockMethodCallHandler(MethodChannel('CNTabRail_$id'), (
        call,
      ) async {
        calls.add(call);
        return null;
      });
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 20; id++) {
        messenger.setMockMethodCallHandler(
          MethodChannel('CNTabRail_$id'),
          null,
        );
      }
    });
  }

  List<MethodCall> named(String method) =>
      calls.where((c) => c.method == method).toList();

  Map<Object?, Object?> creationParams() {
    final create = named('create').single;
    final bytes = (create.arguments as Map)['params'] as Uint8List;
    return const StandardMessageCodec().decodeMessage(
          ByteData.sublistView(bytes),
        )
        as Map<Object?, Object?>;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  const items = [
    CNTabBarItem(label: 'Home', icon: CNSymbol('house')),
    CNTabBarItem(label: 'Search', icon: CNSymbol('magnifyingglass')),
  ];

  Widget rail({bool? labels}) => CupertinoApp(
    home: Align(
      alignment: Alignment.centerRight,
      child: labels == null
          ? CNTabRail(items: items, currentIndex: 0, onTap: (_) {})
          : CNTabRail(
              items: items,
              currentIndex: 0,
              onTap: (_) {},
              showsLabelsWhilePressed: labels,
            ),
    ),
  );

  testWidgets('labels while pressed are on by default and sent at creation', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await tester.pumpWidget(rail());
    await settle(tester);
    expect(creationParams()['labelsWhilePressed'], isTrue);
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  }, skip: skip);

  testWidgets('turning them off is sent with setStyle, in place', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    listen(tester);
    await tester.pumpWidget(rail(labels: true));
    await settle(tester);
    calls.removeWhere((c) => c.method != 'create');

    await tester.pumpWidget(rail(labels: false));
    await settle(tester);

    expect(named('create'), hasLength(1), reason: 'no new native view');
    final styles = named('setStyle');
    expect(styles, hasLength(1));
    expect((styles.single.arguments as Map)['labelsWhilePressed'], isFalse);
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  }, skip: skip);
}
