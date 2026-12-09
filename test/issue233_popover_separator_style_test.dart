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

Map<String, Object?> _payload({
  CNPopoverSeparatorStyle? separatorStyle,
  EdgeInsetsGeometry? rowPadding,
  TextDirection? textDirection,
}) => debugBuildPopoverPayload(
  session: 1,
  content: _rows,
  anchor: Rect.zero,
  edge: 'bottom',
  separatorStyle: separatorStyle,
  rowPadding: rowPadding,
  textDirection: textDirection,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('separatorStyle payload (#233)', () {
    test('carries the insets, thickness and colour', () {
      final payload = _payload(
        separatorStyle: const CNPopoverSeparatorStyle(
          startInset: 4,
          endInset: 2,
          thickness: 0.5,
          color: Color(0xFF112233),
        ),
      );
      expect(payload['separator'], {
        'start': 4.0,
        'end': 2.0,
        'thickness': 0.5,
        'color': 0xFF112233,
      });
    });

    test('sends only what is set', () {
      final payload = _payload(
        separatorStyle: const CNPopoverSeparatorStyle(thickness: 2),
      );
      expect(payload['separator'], {'thickness': 2.0});
    });

    test('none hides the lines', () {
      final payload = _payload(separatorStyle: CNPopoverSeparatorStyle.none);
      expect(payload['separator'], {'hidden': true});
      expect(CNPopoverSeparatorStyle.none.visible, isFalse);
    });

    test('fullWidth runs edge to edge', () {
      final payload = _payload(
        separatorStyle: CNPopoverSeparatorStyle.fullWidth,
      );
      expect(payload['separator'], {'start': 0.0, 'end': 0.0});
    });

    test('is left out when null or all defaults', () {
      expect(_payload().containsKey('separator'), isFalse);
      expect(
        _payload(
          separatorStyle: const CNPopoverSeparatorStyle(),
        ).containsKey('separator'),
        isFalse,
      );
    });

    test('compares by value', () {
      expect(
        const CNPopoverSeparatorStyle(startInset: 0, endInset: 0),
        CNPopoverSeparatorStyle.fullWidth,
      );
      expect(
        const CNPopoverSeparatorStyle(thickness: 1).hashCode,
        const CNPopoverSeparatorStyle(thickness: 1).hashCode,
      );
      expect(
        const CNPopoverSeparatorStyle(),
        isNot(CNPopoverSeparatorStyle.none),
      );
    });
  });

  group('rowPadding payload (#233)', () {
    test('carries directional padding as start and end', () {
      final payload = _payload(
        rowPadding: const EdgeInsetsDirectional.only(
          top: 6,
          bottom: 4,
          start: 20,
          end: 12,
        ),
        textDirection: TextDirection.rtl,
      );
      // Start and end stay start and end in a right-to-left layout.
      expect(payload['rowPadding'], {
        'top': 6.0,
        'bottom': 4.0,
        'start': 20.0,
        'end': 12.0,
      });
    });

    test('resolves physical padding for the direction', () {
      final payload = _payload(
        rowPadding: const EdgeInsets.only(left: 10, right: 3),
        textDirection: TextDirection.rtl,
      );
      expect(payload['rowPadding'], {
        'top': 0.0,
        'bottom': 0.0,
        'start': 3.0,
        'end': 10.0,
      });
    });

    test('is left out when null', () {
      expect(_payload().containsKey('rowPadding'), isFalse);
    });
  });

  group('row title style payload (#233)', () {
    Map<String, Object?> row(CNListItem item) {
      final content = debugEncodePopoverContent(
        CNPopoverContent(
          rows: [CNPopoverRow(id: 'a', item: item)],
        ),
      );
      return (content['rows']! as List).single as Map<String, Object?>;
    }

    test('carries the title size, weight and colour', () {
      final encoded = row(
        const CNListItem(
          title: 'A',
          titleFontSize: 15,
          titleFontWeight: FontWeight.w600,
          titleColor: Color(0xFF990099),
        ),
      );
      expect(encoded['titleSize'], 15.0);
      expect(encoded['titleWeight'], 600);
      expect(encoded['titleColor'], 0xFF990099);
    });

    test('is left out when unset', () {
      final encoded = row(const CNListItem(title: 'A'));
      expect(encoded.containsKey('titleSize'), isFalse);
      expect(encoded.containsKey('titleWeight'), isFalse);
      expect(encoded.containsKey('titleColor'), isFalse);
    });

    test('sends only what is set', () {
      final encoded = row(const CNListItem(title: 'A', titleFontSize: 20));
      expect(encoded['titleSize'], 20.0);
      expect(encoded.containsKey('titleWeight'), isFalse);
      expect(encoded.containsKey('titleColor'), isFalse);
    });

    test('rejects a size that is not positive', () {
      expect(
        () => CNListItem(title: 'A', titleFontSize: 0),
        throwsAssertionError,
      );
    });
  });

  group('CNPopover.show', () {
    const channel = MethodChannel('cn_popover');
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('sends the separator style and row padding on iOS', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final key = GlobalKey();
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(child: SizedBox(key: key, width: 40, height: 40)),
        ),
      );
      unawaited(
        CNPopover.show(
          context: key.currentContext!,
          anchorKey: key,
          content: _rows,
          rowPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          separatorStyle: CNPopoverSeparatorStyle.none,
        ),
      );
      await tester.pump();
      final show = calls.firstWhere((c) => c.method == 'show');
      final args = show.arguments as Map;
      expect(args['separator'], {'hidden': true});
      expect(args['rowPadding'], {
        'top': 4.0,
        'bottom': 4.0,
        'start': 12.0,
        'end': 12.0,
      });
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('the fallback popup takes the row padding', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final key = GlobalKey();
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(child: SizedBox(key: key, width: 40, height: 40)),
        ),
      );
      const padding = EdgeInsetsDirectional.fromSTEB(30, 2, 10, 2);
      unawaited(
        CNPopover.show(
          context: key.currentContext!,
          content: _rows,
          rowPadding: padding,
        ),
      );
      await tester.pumpAndSettle();
      final tiles = tester.widgetList<CupertinoListTile>(
        find.byType(CupertinoListTile),
      );
      expect(tiles, hasLength(2));
      expect(tiles.every((t) => t.padding == padding), isTrue);
      Navigator.of(tester.element(find.text('A'))).pop();
      await tester.pumpAndSettle();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('the fallback popup takes the row title style', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final key = GlobalKey();
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(child: SizedBox(key: key, width: 40, height: 40)),
        ),
      );
      unawaited(
        CNPopover.show(
          context: key.currentContext!,
          rowFontSize: 13,
          content: const CNPopoverContent(
            rows: [
              CNPopoverRow(
                id: 'a',
                item: CNListItem(
                  title: 'A',
                  titleFontSize: 18,
                  titleFontWeight: FontWeight.w700,
                  titleColor: Color(0xFF990099),
                ),
              ),
              CNPopoverRow(
                id: 'b',
                item: CNListItem(title: 'B'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final styled = tester.widget<Text>(find.text('A')).style!;
      expect(styled.fontSize, 18);
      expect(styled.fontWeight, FontWeight.w700);
      expect(styled.color, const Color(0xFF990099));
      final plain = tester.widget<Text>(find.text('B')).style!;
      expect(plain.fontSize, 13);
      expect(plain.color, isNull);
      Navigator.of(tester.element(find.text('A'))).pop();
      await tester.pumpAndSettle();
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
