import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _rows = CNPopoverContent(
  rows: [
    CNPopoverRow(
      id: 'a',
      item: CNListItem(title: 'A'),
    ),
    CNPopoverRow(
      id: 'b',
      item: CNListItem(title: 'B'),
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('cn_popover');
  const codec = StandardMethodCodec();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> fromNative(String method, Map<String, Object?> args) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          codec.encodeMethodCall(MethodCall(method, args)),
          (_) {},
        );
  }

  group('onRowSelected on iOS', () {
    late Completer<Object?> answer;
    late int session;

    Future<GlobalKey> pump(WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      answer = Completer<Object?>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) {
            if (call.method == 'show') {
              session = (call.arguments as Map)['session'] as int;
              return answer.future;
            }
            return Future<Object?>.value();
          });
      final key = GlobalKey();
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(child: SizedBox(key: key, width: 40, height: 40)),
        ),
      );
      return key;
    }

    testWidgets('gets the tapped row before show answers', (tester) async {
      final key = await pump(tester);
      final selected = <String>[];
      String? result;
      var answered = false;
      unawaited(
        CNPopover.show(
          context: key.currentContext!,
          anchorKey: key,
          content: _rows,
          onRowSelected: selected.add,
        ).then((id) {
          result = id;
          answered = true;
        }),
      );
      await tester.pump();

      await fromNative('onRowSelected', {'session': session, 'id': 'b'});
      await tester.pump();
      expect(selected, ['b']);
      expect(answered, isFalse);

      answer.complete('b');
      await tester.pump();
      expect(answered, isTrue);
      expect(result, 'b');
      expect(selected, ['b']);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('drops an event for another popover', (tester) async {
      final key = await pump(tester);
      final selected = <String>[];
      unawaited(
        CNPopover.show(
          context: key.currentContext!,
          anchorKey: key,
          content: _rows,
          onRowSelected: selected.add,
        ),
      );
      await tester.pump();

      await fromNative('onRowSelected', {'session': session + 1, 'id': 'a'});
      await tester.pump();
      expect(selected, isEmpty);

      answer.complete(null);
      await tester.pump();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('is optional', (tester) async {
      final key = await pump(tester);
      String? result;
      unawaited(
        CNPopover.show(
          context: key.currentContext!,
          anchorKey: key,
          content: _rows,
        ).then((id) => result = id),
      );
      await tester.pump();

      await fromNative('onRowSelected', {'session': session, 'id': 'a'});
      answer.complete('a');
      await tester.pump();
      expect(result, 'a');
      debugDefaultTargetPlatformOverride = null;
    });
  });

  testWidgets('the fallback popup calls onRowSelected before it answers', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final key = GlobalKey();
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(child: SizedBox(key: key, width: 40, height: 40)),
      ),
    );
    final events = <String>[];
    unawaited(
      CNPopover.show(
        context: key.currentContext!,
        content: _rows,
        onRowSelected: (id) => events.add('selected $id'),
      ).then((id) => events.add('answer $id')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(events, ['selected a', 'answer a']);
    debugDefaultTargetPlatformOverride = null;
  });
}
