import 'dart:io' show Platform;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:cupertino_native_better/utils/list_item_encoder.dart';
import 'package:cupertino_native_better/utils/popup_menu_encoder.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// `CNSymbol.weight` reaches every native payload that carries a symbol
/// (#218).
void main() {
  int? resolve(Color? c) => c?.toARGB32();

  group('encoders', () {
    test('a menu without weights sends none', () {
      final encoded = encodePopupMenuEntries(const [
        CNPopupMenuItem(label: 'A', icon: CNSymbol('trash')),
        CNPopupMenuItem(label: 'B'),
      ], resolveColor: resolve);
      expect(encoded.containsKey('sfSymbolWeights'), isFalse);
    });

    test('a menu sends one weight per entry, dividers included', () {
      final encoded = encodePopupMenuEntries(const [
        CNPopupMenuItem(
          label: 'A',
          icon: CNSymbol('trash', weight: CNSymbolWeight.semibold),
        ),
        CNPopupMenuDivider(),
        CNPopupMenuItem(label: 'B', icon: CNSymbol('star')),
        CNPopupMenuSubmenu(
          label: 'More',
          icon: CNSymbol('ellipsis', weight: CNSymbolWeight.black),
          items: [
            CNPopupMenuItem(
              label: 'C',
              icon: CNSymbol('bolt', weight: CNSymbolWeight.thin),
            ),
          ],
        ),
      ], resolveColor: resolve);
      expect(encoded['sfSymbolWeights'], ['semibold', null, null, 'black']);
      final submenu = (encoded['submenus'] as List)[3] as Map;
      expect(submenu['sfSymbolWeights'], ['thin']);
    });

    test('a checked icon brings its own weight', () {
      final encoded = encodePopupMenuEntries(
        const [
          CNPopupMenuItem(
            label: 'A',
            checked: true,
            icon: CNSymbol('star', weight: CNSymbolWeight.black),
          ),
        ],
        resolveColor: resolve,
        checkedIcon: const CNSymbol('checkmark', weight: CNSymbolWeight.bold),
      );
      expect(encoded['sfSymbolWeights'], ['bold']);
    });

    test('a list row sends its leading symbol weight', () {
      expect(
        encodeListItem(
          const CNListItem(
            title: 'Row',
            leadingSymbol: CNSymbol('star', weight: CNSymbolWeight.heavy),
          ),
        )['leadingSfSymbolWeight'],
        'heavy',
      );
      expect(
        encodeListItem(
          const CNListItem(title: 'Row', leadingSymbol: CNSymbol('star')),
        ).containsKey('leadingSfSymbolWeight'),
        isFalse,
      );
    });

    test('a popover sends the checked symbol and toggle weights', () {
      final payload = debugBuildPopoverPayload(
        session: 1,
        content: const CNPopoverContent(
          rows: [
            CNPopoverRow(
              id: 'a',
              item: CNListItem(title: 'A'),
              checked: true,
              checkedIcon: CNSymbol('checkmark', weight: CNSymbolWeight.light),
            ),
          ],
          toggles: [
            CNPopoverToggle(
              id: 't',
              label: 'T',
              symbol: CNSymbol('folder', weight: CNSymbolWeight.medium),
              value: false,
            ),
          ],
        ),
        anchor: Rect.zero,
        edge: 'top',
      );
      final content = payload['content'] as Map;
      expect((content['rows'] as List).single['checkedSymbolWeight'], 'light');
      expect((content['toggles'] as List).single['sfSymbolWeight'], 'medium');
    });
  });

  group('CNTabBarNative', () {
    const channel = MethodChannel('cn_native_tab_bar');
    final enables = <Map<Object?, Object?>>[];

    setUp(() {
      enables.clear();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'enable') {
              enables.add(call.arguments as Map<Object?, Object?>);
            }
            return null;
          });
    });

    tearDown(() async {
      await CNTabBarNative.disable();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    test(
      'tabs, rows and the accessory send their weights',
      () async {
        await CNTabBarNative.enable(
          tabs: const [
            CNTab(
              title: 'A',
              sfSymbol: CNSymbol('house', weight: CNSymbolWeight.thin),
              activeSfSymbol: CNSymbol(
                'house.fill',
                weight: CNSymbolWeight.bold,
              ),
              nativeList: CNNativeList(
                items: [
                  CNListItem(
                    title: 'Row',
                    leadingSymbol: CNSymbol(
                      'star',
                      weight: CNSymbolWeight.heavy,
                    ),
                  ),
                ],
              ),
            ),
            // No active symbol: the selected tab keeps the symbol's weight.
            CNTab(
              title: 'B',
              sfSymbol: CNSymbol('person', weight: CNSymbolWeight.black),
            ),
            CNTab(title: 'C', sfSymbol: CNSymbol('gear')),
          ],
          bottomAccessory: const CNTabAccessory(
            text: 'Now playing',
            sfSymbol: CNSymbol('music.note', weight: CNSymbolWeight.semibold),
          ),
        );
        final tabs = (enables.single['tabs'] as List).cast<Map>();
        expect(tabs[0]['sfSymbolWeight'], 'thin');
        expect(tabs[0]['activeSfSymbolWeight'], 'bold');
        expect(tabs[1]['sfSymbolWeight'], 'black');
        expect(tabs[1]['activeSfSymbolWeight'], 'black');
        expect(tabs[2].containsKey('sfSymbolWeight'), isFalse);
        expect(tabs[2].containsKey('activeSfSymbolWeight'), isFalse);
        final row =
            ((tabs[0]['nativeList'] as Map)['items'] as List).single as Map;
        expect(row['leadingSfSymbolWeight'], 'heavy');
        expect(
          (enables.single['bottomAccessory'] as Map)['sfSymbolWeight'],
          'semibold',
        );
      },
      skip: !(Platform.isMacOS || Platform.isIOS),
    );
  });

  group('platform views', () {
    final created = <String, Map<Object?, Object?>>{};
    final calls = <String, List<MethodCall>>{};

    void mockNative(WidgetTester tester) {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final args = call.arguments as Map;
          final params = args['params'] as Uint8List?;
          if (params != null) {
            created[args['viewType'] as String] =
                const StandardMessageCodec().decodeMessage(
                      ByteData.sublistView(params),
                    )
                    as Map<Object?, Object?>;
          }
        }
        return null;
      });
      for (final prefix in [
        'CupertinoNativeIcon',
        'CupertinoNativeButton',
        'CupertinoNativeSegmentedControl',
        'CupertinoNativeTabBar',
      ]) {
        for (var id = 0; id < 20; id++) {
          messenger.setMockMethodCallHandler(MethodChannel('${prefix}_$id'), (
            call,
          ) async {
            (calls[prefix] ??= []).add(call);
            return null;
          });
        }
      }
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
        for (final prefix in [
          'CupertinoNativeIcon',
          'CupertinoNativeButton',
          'CupertinoNativeSegmentedControl',
          'CupertinoNativeTabBar',
        ]) {
          for (var id = 0; id < 20; id++) {
            messenger.setMockMethodCallHandler(
              MethodChannel('${prefix}_$id'),
              null,
            );
          }
        }
      });
    }

    Future<void> pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(CupertinoApp(home: Center(child: child)));
      // Let PlatformViewGuard's debug delay pass so the UiKitView is built.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    }

    Map<Object?, Object?> createdFor(String fragment) =>
        created.entries.firstWhere((e) => e.key.contains(fragment)).value;

    setUp(() {
      created.clear();
      calls.clear();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    });

    testWidgets(
      'CNIcon sends the weight, its change and its removal',
      (tester) async {
        mockNative(tester);
        await pump(
          tester,
          const CNIcon(
            symbol: CNSymbol('heart', weight: CNSymbolWeight.semibold),
          ),
        );
        expect((createdFor('Icon')['style'] as Map)['iconWeight'], 'semibold');

        await pump(
          tester,
          const CNIcon(symbol: CNSymbol('heart', weight: CNSymbolWeight.black)),
        );
        await pump(tester, const CNIcon(symbol: CNSymbol('heart')));
        final sent = [
          for (final c in calls['CupertinoNativeIcon'] ?? <MethodCall>[])
            if (c.method == 'setStyle' &&
                (c.arguments as Map).containsKey('iconWeight'))
              (c.arguments as Map)['iconWeight'],
        ];
        expect(sent, ['black', '']);
        debugDefaultTargetPlatformOverride = null;
      },
      skip: !(Platform.isMacOS || Platform.isIOS),
    );

    testWidgets('CNButton sends its icon weight', (tester) async {
      mockNative(tester);
      await pump(
        tester,
        CNButton.icon(
          icon: const CNSymbol(
            'chevron.backward',
            size: 17,
            weight: CNSymbolWeight.semibold,
          ),
          onPressed: () {},
        ),
      );
      expect(createdFor('Button')['buttonIconWeight'], 'semibold');
      debugDefaultTargetPlatformOverride = null;
    }, skip: !(Platform.isMacOS || Platform.isIOS));

    testWidgets(
      'CNSegmentedControl sends one weight per symbol',
      (tester) async {
        mockNative(tester);
        await pump(
          tester,
          CNSegmentedControl(
            labels: const ['', ''],
            sfSymbols: const [
              CNSymbol('bolt', weight: CNSymbolWeight.thin),
              CNSymbol('bolt'),
            ],
            selectedIndex: 0,
            onValueChanged: (_) {},
          ),
        );
        expect(createdFor('Segmented')['sfSymbolWeights'], ['thin', null]);
        debugDefaultTargetPlatformOverride = null;
      },
      skip: !(Platform.isMacOS || Platform.isIOS),
    );

    testWidgets(
      'CNTabBar sends the item and selected item weights',
      (tester) async {
        mockNative(tester);
        await pump(
          tester,
          SizedBox(
            height: 100,
            child: CNTabBar(
              items: const [
                CNTabBarItem(
                  label: 'A',
                  icon: CNSymbol('person', weight: CNSymbolWeight.thin),
                  activeIcon: CNSymbol(
                    'person.fill',
                    weight: CNSymbolWeight.bold,
                  ),
                ),
                CNTabBarItem(label: 'B', icon: CNSymbol('gear')),
              ],
              currentIndex: 0,
              onTap: (_) {},
            ),
          ),
        );
        final params = createdFor('TabBar');
        expect(params['sfSymbolWeights'], ['thin', null]);
        expect(params['activeSfSymbolWeights'], ['bold', null]);
        // Let the bar's pending size request run out.
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        debugDefaultTargetPlatformOverride = null;
      },
      skip: !(Platform.isMacOS || Platform.isIOS),
    );
  });
}
