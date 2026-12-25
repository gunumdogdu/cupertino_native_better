import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart' show showCupertinoDialog;
import 'package:flutter/material.dart';

/// Issue #269: before Flutter 3.50.3, going back to a page with a CN control
/// could leave an iOS app with an empty accessibility tree. The screen looks
/// normal and takes taps, but VoiceOver and UI tests have nothing to read.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/269
///
/// Read the accessibility tree (VoiceOver, the Accessibility Inspector or a
/// UI test) after each of these. The page's text and buttons should be there:
///
///  * *Tab 2*, then *Tab 1*: the reporter's example. Whether the tree empties
///    depends on how many elements the page has, so the page is exactly
///    theirs.
///  * With `EXTRA=true`, *Drawer*, then a tap beside it: the drawer blocks
///    the page under it.
///  * With `EXTRA=true`, *Dialog*: it fades in, with a control of its own.
///    Then *Close*.
class Issue269AccessibilityTreeTestPage extends StatefulWidget {
  const Issue269AccessibilityTreeTestPage({super.key});

  @override
  State<Issue269AccessibilityTreeTestPage> createState() =>
      _Issue269AccessibilityTreeTestPageState();
}

class _Issue269AccessibilityTreeTestPageState
    extends State<Issue269AccessibilityTreeTestPage> {
  final _scaffold = GlobalKey<ScaffoldState>();
  static const _extra = bool.fromEnvironment('EXTRA');
  int _index = 0;

  void _openDialog() => showCupertinoDialog<void>(
    context: context,
    builder: (context) => Center(
      child: Material(
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('In the dialog'),
              CNSwitch(
                value: true,
                onChanged: (_) {},
                semanticLabel: 'Dialog switch',
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    key: _scaffold,
    drawer: _extra
        ? const Drawer(child: Center(child: Text('In the drawer')))
        : null,
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                Column(
                  children: [
                    CNSwitch(
                      value: true,
                      onChanged: (_) {},
                      semanticLabel: 'Switch',
                    ),
                    const Text('Page 1'),
                    if (_extra) ...[
                      TextButton(
                        onPressed: () => _scaffold.currentState!.openDrawer(),
                        child: const Text('Drawer'),
                      ),
                      TextButton(
                        onPressed: _openDialog,
                        child: const Text('Dialog'),
                      ),
                    ],
                  ],
                ),
                for (var i = 2; i <= 4; i++) Text('Page $i'),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 4; i++)
                TextButton(
                  onPressed: () => setState(() => _index = i),
                  child: Text('Tab ${i + 1}'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
