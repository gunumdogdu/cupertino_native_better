import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #243: `CNPopover.show(onRowSelected:)`, the tapped row's id as soon
/// as it is tapped, before `show` answers.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/243
///
/// The field opens a popover of six years. The field and "Selected" update
/// from `onRowSelected`, while the popover is still closing; "Answered"
/// shows how long after that `show` returned the same id.
class Issue243PopoverOnRowSelectedTestPage extends StatefulWidget {
  const Issue243PopoverOnRowSelectedTestPage({super.key});

  @override
  State<Issue243PopoverOnRowSelectedTestPage> createState() =>
      _Issue243PopoverOnRowSelectedTestPageState();
}

class _Issue243PopoverOnRowSelectedTestPageState
    extends State<Issue243PopoverOnRowSelectedTestPage> {
  final GlobalKey _field = GlobalKey();
  int _year = 2020;
  String _selected = '—';
  String _answered = '—';

  static const List<int> _years = [2023, 2022, 2021, 2020, 2019, 2018];

  Future<void> _open() async {
    final fieldContext = _field.currentContext;
    if (fieldContext == null) return;
    final watch = Stopwatch();
    final id = await CNPopover.show(
      context: fieldContext,
      anchorKey: _field,
      width: 220,
      onRowSelected: (id) {
        watch.start();
        debugPrint('CNB_ROW_SELECTED $id');
        setState(() {
          _selected = id;
          _year = int.tryParse(id) ?? _year;
        });
      },
      content: CNPopoverContent(
        rows: [
          for (final y in _years)
            CNPopoverRow(
              id: '$y',
              item: CNListItem(title: '$y'),
              checked: y == _year,
            ),
        ],
      ),
    );
    debugPrint('CNB_ANSWER $id after ${watch.elapsedMilliseconds} ms');
    if (!mounted) return;
    setState(() {
      _answered = id == null
          ? 'null'
          : '$id, ${watch.elapsedMilliseconds} ms after onRowSelected';
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#243 onRowSelected'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: GestureDetector(
                key: _field,
                onTap: _open,
                child: Container(
                  width: 160,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: CupertinoColors.systemGrey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text('Year: $_year')),
                      const Icon(CupertinoIcons.chevron_down, size: 16),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Selected: $_selected'),
            const SizedBox(height: 8),
            Text('Answered: $_answered'),
          ],
        ),
      ),
    );
  }
}
