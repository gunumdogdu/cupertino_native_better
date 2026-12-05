import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #223: `CNPopover` row font, right-to-left rows, content padding,
/// and appearing already scrolled to the selected row.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/223
///
/// ### The claims
///
/// 1. Rows always use the system font: no family, size or weight.
/// 2. In an app that is right to left from Dart, the arrow edge follows it
///    but the rows stay left to right.
/// 3. The rows have no padding above the first and below the last one.
/// 4. A long list opens at the first row, with the checked one off screen.
///
/// ### How this screen proves it
///
/// A field opens a popover of 68 years (2027 to 1960) with 2015 checked.
/// The switches turn each new option on:
///
///  * **Font**: `rowFontFamily: 'Tajawal'`, `rowFontSize: 17`,
///    `rowFontWeight: FontWeight.w500`.
///  * **RTL**: the page is wrapped in a right-to-left `Directionality`; the
///    rows mirror (years on the right, checkmark on the left).
///  * **Padding**: `contentPadding: EdgeInsets.symmetric(vertical: 8)`.
///  * **Scroll**: `scrollToSelectedItem: true`; the popover appears with
///    2015 in the middle, and nothing is seen to scroll as it opens.
///
/// All off is the old behaviour. With `autoCycle` the popover opens by
/// itself: all off, then all on, then all on right to left, printing
/// `CNB_SHOT <step>` while each is open.
class Issue223PopoverRowStyleTestPage extends StatefulWidget {
  const Issue223PopoverRowStyleTestPage({super.key, this.autoCycle = false});

  final bool autoCycle;

  @override
  State<Issue223PopoverRowStyleTestPage> createState() =>
      _Issue223PopoverRowStyleTestPageState();
}

class _Issue223PopoverRowStyleTestPageState
    extends State<Issue223PopoverRowStyleTestPage> {
  final GlobalKey _field = GlobalKey();
  int _selected = 2015;
  bool _font = true;
  bool _rtl = false;
  bool _padding = true;
  bool _scroll = true;
  String _status = '—';

  static final List<int> _years = [for (var y = 2027; y >= 1960; y--) y];

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _cycle());
    }
  }

  Future<void> _cycle() async {
    Future<void> step(
      String name, {
      required bool on,
      required bool rtl,
      int selected = 2015,
    }) async {
      setState(() {
        _font = on;
        _padding = on;
        _scroll = on;
        _rtl = rtl;
        _selected = selected;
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
    await step('off', on: false, rtl: false);
    await step('on', on: true, rtl: false);
    await step('on_rtl', on: true, rtl: true);
    // The top padding shows at the top of the list.
    await step('top_off', on: false, rtl: false, selected: 2027);
    await step('top_on', on: true, rtl: false, selected: 2027);
    debugPrint('CNB_SHOT done');
  }

  Future<void> _open() async {
    final fieldContext = _field.currentContext;
    if (fieldContext == null) return;
    final id = await CNPopover.show(
      context: fieldContext,
      anchorKey: _field,
      width: 180,
      rowFontFamily: _font ? 'Tajawal' : null,
      rowFontSize: _font ? 17 : null,
      rowFontWeight: _font ? FontWeight.w500 : null,
      contentPadding: _padding ? const EdgeInsets.symmetric(vertical: 8) : null,
      scrollToSelectedItem: _scroll,
      content: CNPopoverContent(
        rows: [
          for (final y in _years)
            CNPopoverRow(
              id: '$y',
              item: CNListItem(title: '$y'),
              checked: y == _selected,
            ),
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

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) {
    return CupertinoListTile(
      title: Text(label),
      trailing: CupertinoSwitch(value: value, onChanged: onChanged),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
      child: CupertinoPageScaffold(
        navigationBar: const CupertinoNavigationBar(
          middle: Text('#223 Popover rows'),
        ),
        child: SafeArea(
          child: ListView(
            children: [
              CupertinoListSection.insetGrouped(
                header: const Text('Options'),
                children: [
                  _switch(
                    'Font (Tajawal 17 w500)',
                    _font,
                    (v) => setState(() => _font = v),
                  ),
                  _switch(
                    'Right to left',
                    _rtl,
                    (v) => setState(() => _rtl = v),
                  ),
                  _switch(
                    'Padding (vertical 8)',
                    _padding,
                    (v) => setState(() => _padding = v),
                  ),
                  _switch(
                    'Scroll to selected',
                    _scroll,
                    (v) => setState(() => _scroll = v),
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
