import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #233: `CNPopover.show(separatorStyle:, rowPadding:)`, the lines
/// between the rows and between the switches, and the space inside each row.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/233
///
/// ### The claims
///
/// 1. The lines between rows always start 16 points in (or after the
///    icons), with the system hairline and colour: they can't run edge to
///    edge, be thicker, take another colour or be removed.
/// 2. The space inside each row is fixed at 16 points at the sides and 8
///    above and below.
///
/// ### How this screen proves it
///
/// A field opens a popover of six years (2020 checked) and two switches.
/// The segmented control picks the separator style:
///
///  * **Default**: no `separatorStyle`, the system lines (unchanged).
///  * **None**: `CNPopoverSeparatorStyle.none`, no lines at all.
///  * **Full**: `CNPopoverSeparatorStyle.fullWidth`, edge to edge.
///  * **Custom**: 24 points in at both ends, 2 points thick, purple.
///
/// The switch sets `rowPadding: EdgeInsetsDirectional.symmetric(
/// horizontal: 28, vertical: 14)`; the default lines then start at 28, still
/// under the text. The second switch styles row titles through `CNListItem`:
/// the checked year 17 pt semibold purple, 2023 at 22 pt, the rest as they
/// are. With `autoCycle` the popover opens by itself for each
/// style, then with the row padding, then right to left, then with the
/// title styles, printing
/// `CNB_SHOT <step>` while each is open.
class Issue233PopoverSeparatorStyleTestPage extends StatefulWidget {
  const Issue233PopoverSeparatorStyleTestPage({
    super.key,
    this.autoCycle = false,
  });

  final bool autoCycle;

  @override
  State<Issue233PopoverSeparatorStyleTestPage> createState() =>
      _Issue233PopoverSeparatorStyleTestPageState();
}

enum _Style { system, none, full, custom }

class _Issue233PopoverSeparatorStyleTestPageState
    extends State<Issue233PopoverSeparatorStyleTestPage> {
  final GlobalKey _field = GlobalKey();
  _Style _style = _Style.system;
  bool _rowPadding = false;
  bool _titleStyle = false;
  bool _rtl = false;
  int _selected = 2020;
  String _status = '—';

  static const List<int> _years = [2023, 2022, 2021, 2020, 2019, 2018];

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _cycle());
    }
  }

  Future<void> _cycle() async {
    Future<void> step(
      String name,
      _Style style, {
      bool rowPadding = false,
      bool rtl = false,
      bool titleStyle = false,
    }) async {
      setState(() {
        _style = style;
        _rowPadding = rowPadding;
        _rtl = rtl;
        _titleStyle = titleStyle;
      });
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      unawaited(_open());
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      debugPrint('CNB_SHOT $name');
      await Future<void>.delayed(const Duration(milliseconds: 2500));
      await CNPopover.dismiss();
      await Future<void>.delayed(const Duration(milliseconds: 800));
    }

    await Future<void>.delayed(const Duration(seconds: 2));
    await step('system', _Style.system);
    await step('none', _Style.none);
    await step('full', _Style.full);
    await step('custom', _Style.custom);
    await step('system_padding', _Style.system, rowPadding: true);
    await step(
      'custom_padding_rtl',
      _Style.custom,
      rowPadding: true,
      rtl: true,
    );
    await step('title_style', _Style.full, titleStyle: true);
    debugPrint('CNB_SHOT done');
  }

  CNPopoverSeparatorStyle? get _separatorStyle => switch (_style) {
    _Style.system => null,
    _Style.none => CNPopoverSeparatorStyle.none,
    _Style.full => CNPopoverSeparatorStyle.fullWidth,
    _Style.custom => const CNPopoverSeparatorStyle(
      startInset: 24,
      endInset: 24,
      thickness: 2,
      color: Color(0xFF990099),
    ),
  };

  Future<void> _open() async {
    final fieldContext = _field.currentContext;
    if (fieldContext == null) return;
    final id = await CNPopover.show(
      context: fieldContext,
      anchorKey: _field,
      width: 220,
      separatorStyle: _separatorStyle,
      rowPadding: _rowPadding
          ? const EdgeInsetsDirectional.symmetric(horizontal: 28, vertical: 14)
          : null,
      content: CNPopoverContent(
        rows: [
          for (final y in _years)
            CNPopoverRow(
              id: '$y',
              item: CNListItem(
                title: '$y',
                titleFontSize: !_titleStyle
                    ? null
                    : y == _selected
                    ? 17
                    : y == 2023
                    ? 22
                    : null,
                titleFontWeight: _titleStyle && y == _selected
                    ? FontWeight.w600
                    : null,
                titleColor: _titleStyle && y == _selected
                    ? const Color(0xFF990099)
                    : null,
              ),
              checked: y == _selected,
            ),
        ],
        toggles: const [
          CNPopoverToggle(id: 'gcc', label: 'GCC specs', value: true),
          CNPopoverToggle(id: 'warranty', label: 'Warranty', value: false),
        ],
      ),
    );
    if (!mounted) return;
    setState(() {
      _status = '$id';
      final year = int.tryParse(id ?? '');
      if (year != null) _selected = year;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
      child: CupertinoPageScaffold(
        navigationBar: const CupertinoNavigationBar(
          middle: Text('#233 Popover separators'),
        ),
        child: SafeArea(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: CupertinoSlidingSegmentedControl<_Style>(
                  groupValue: _style,
                  onValueChanged: (v) => setState(() => _style = v ?? _style),
                  children: const {
                    _Style.system: Text('Default'),
                    _Style.none: Text('None'),
                    _Style.full: Text('Full'),
                    _Style.custom: Text('Custom'),
                  },
                ),
              ),
              CupertinoListSection.insetGrouped(
                children: [
                  CupertinoListTile(
                    title: const Text('Row padding (28 / 14)'),
                    trailing: CupertinoSwitch(
                      value: _rowPadding,
                      onChanged: (v) => setState(() => _rowPadding = v),
                    ),
                  ),
                  CupertinoListTile(
                    title: const Text('Row title styles'),
                    trailing: CupertinoSwitch(
                      value: _titleStyle,
                      onChanged: (v) => setState(() => _titleStyle = v),
                    ),
                  ),
                  CupertinoListTile(
                    title: const Text('Right to left'),
                    trailing: CupertinoSwitch(
                      value: _rtl,
                      onChanged: (v) => setState(() => _rtl = v),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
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
                          Expanded(child: Text('Year: $_selected')),
                          const Icon(CupertinoIcons.chevron_down, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Last result: $_status'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
