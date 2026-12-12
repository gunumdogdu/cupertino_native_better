import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Issue #247: an inline `CNDatePicker` in a `showCupertinoModalPopup`
/// froze the app when the popup was closed by a tap on the dimmed area.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/247
///
/// The reporter's example, run with `OBSERVER=true` (their app has a
/// `CNTabBarRouteObserver`):
///
///  * **Open original popup:** the picker stays in the popup while it
///    closes. Tap the dimmed area above it: the popup froze partway down
///    and the app stopped responding.
///  * **Open popup with workaround:** the reporter's workaround, which
///    swaps the picker for a same-size box and waits a frame before it
///    pops.
///
/// "Closed" counts the popups that finished closing, so a freeze shows as a
/// count that stops going up.
class Issue247DatePickerPopupDismissTestPage extends StatefulWidget {
  const Issue247DatePickerPopupDismissTestPage({super.key});

  @override
  State<Issue247DatePickerPopupDismissTestPage> createState() =>
      _Issue247DatePickerPopupDismissTestPageState();
}

class _Issue247DatePickerPopupDismissTestPageState
    extends State<Issue247DatePickerPopupDismissTestPage> {
  int _closed = 0;
  String _last = '—';

  Future<void> _open({required bool detachOnClose}) async {
    final result = await _showCalendar(context, detachOnClose: detachOnClose);
    if (!mounted) return;
    debugPrint('CNB247_CLOSED ${_closed + 1} result=$result');
    setState(() {
      _closed++;
      _last = result == null ? 'cancelled' : _format(result);
    });
  }

  static String _format(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => _open(detachOnClose: false),
                child: const Text('Open original popup'),
              ),
              TextButton(
                onPressed: () => _open(detachOnClose: true),
                child: const Text('Open popup with workaround'),
              ),
              const SizedBox(height: 16),
              Text('Closed: $_closed'),
              Text('Last: $_last'),
            ],
          ),
        ),
      ),
    );
  }
}

/// The reporter's popup, unchanged apart from its imports.
Future<DateTime?> _showCalendar(
  BuildContext context, {
  required bool detachOnClose,
}) {
  final today = DateUtils.dateOnly(DateTime.now());
  var selectedDate = today;
  final pickerKey = GlobalKey();
  Size? placeholderSize;

  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (popup, setPopupState) {
        Future<void> dismiss(DateTime? result) async {
          if (detachOnClose) {
            if (placeholderSize != null) return;
            final box = pickerKey.currentContext?.findRenderObject();
            setPopupState(() {
              placeholderSize = box is RenderBox && box.hasSize
                  ? box.size
                  : Size.zero;
            });
            // Let Flutter remove the platform view before the reverse
            // transition.
            await WidgetsBinding.instance.endOfFrame;
          }
          if (popup.mounted && ModalRoute.of(popup)?.isCurrent == true) {
            Navigator.of(popup).pop(result);
          }
        }

        final picker = placeholderSize == null
            ? Padding(
                key: pickerKey,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: CNDatePicker(
                  mode: CNDatePickerMode.date,
                  style: CNDatePickerStyle.inline,
                  value: selectedDate,
                  minimumDate: DateTime(1900),
                  maximumDate: today,
                  locale: Localizations.localeOf(popup),
                  onChanged: (date) =>
                      setPopupState(() => selectedDate = date),
                ),
              )
            : SizedBox.fromSize(size: placeholderSize);
        final panel = Material(
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Date of birth'),
                ),
                Flexible(child: SingleChildScrollView(child: picker)),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => unawaited(dismiss(null)),
                        child: const Text('Cancel'),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () => unawaited(dismiss(selectedDate)),
                        child: const Text('OK'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        if (!detachOnClose) return panel;
        return PopScope<DateTime>(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) unawaited(dismiss(result));
          },
          child: panel,
        );
      },
    ),
  );
}
