import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// #245: a CNButton disposed while one of its native calls is still
/// running must not read its context afterwards ("This widget has been
/// unmounted").
void main() {
  // Calls with these names wait for [held] once [holding] is on.
  final heldMethods = <String>{};
  var holding = false;
  late Completer<void> held;

  void mockNative(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (call) async => null,
    );
    for (var id = 0; id < 40; id++) {
      messenger.setMockMethodCallHandler(
        MethodChannel('CupertinoNativeButton_$id'),
        (call) async {
          if (holding && heldMethods.contains(call.method)) {
            await held.future;
          }
          return call.method == 'getIntrinsicSize'
              ? {'width': 44.0, 'height': 44.0}
              : null;
        },
      );
    }
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (var id = 0; id < 40; id++) {
        messenger.setMockMethodCallHandler(
          MethodChannel('CupertinoNativeButton_$id'),
          null,
        );
      }
    });
  }

  Widget app({required CNSymbol icon, required bool show}) {
    return CupertinoApp(
      home: Center(
        child: show
            ? CNButton.icon(icon: icon, onPressed: () {})
            : const SizedBox(),
      ),
    );
  }

  /// Shows a button with [before], changes it to [after] while
  /// [methods] are held, removes the button, then lets them answer.
  Future<void> disposeWhileHeld(
    WidgetTester tester, {
    required Set<String> methods,
    required CNSymbol before,
    required CNSymbol after,
  }) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    heldMethods
      ..clear()
      ..addAll(methods);
    holding = false;
    held = Completer<void>();
    mockNative(tester);

    await tester.pumpWidget(app(icon: before, show: true));
    await tester.pumpAndSettle();

    holding = true;
    await tester.pumpWidget(app(icon: after, show: true));
    await tester.pump();
    await tester.pumpWidget(app(icon: after, show: false));
    await tester.pump();

    held.complete();
    holding = false;
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  }

  testWidgets(
    'an icon change answered after the button is gone throws nothing',
    (tester) async {
      await disposeWhileHeld(
        tester,
        methods: {'setButtonIcon'},
        before: const CNSymbol('heart', color: CupertinoColors.systemRed),
        after: const CNSymbol('heart', color: CupertinoColors.systemBlue),
      );
      expect(tester.takeException(), isNull);
    },
    skip: !PlatformVersion.shouldUseNativeControls,
  );

  testWidgets(
    'palette colours are not resolved after the button is gone',
    (tester) async {
      await disposeWhileHeld(
        tester,
        methods: {'setEnabled'},
        before: const CNSymbol(
          'cloud.sun.fill',
          paletteColors: [
            CupertinoColors.systemGrey,
            CupertinoColors.systemYellow,
          ],
        ),
        after: const CNSymbol(
          'cloud.rain.fill',
          paletteColors: [
            CupertinoColors.systemGrey,
            CupertinoColors.systemBlue,
          ],
        ),
      );
      expect(tester.takeException(), isNull);
    },
    skip: !PlatformVersion.shouldUseNativeControls,
  );
}
