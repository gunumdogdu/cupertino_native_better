import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #263: the month and year wheels of an inline `CNDatePicker` could
/// not be scrolled inside a scrollable parent; the page took the drag.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/263
///
/// The reporter's example: an inline picker at the top of a
/// `SingleChildScrollView` with content below it.
///
///  * Tap the month and year above the calendar, then drag a wheel up or
///    down: the wheel should turn and "Scroll" should stay at 0.
///  * Drag up or down anywhere else on the calendar, also beside the wheels:
///    the page should scroll, as it does around a `UIDatePicker` in a
///    `UIScrollView`.
///  * Drag the days sideways: the calendar should turn its page.
///
/// "Scroll" and "Value" stay in view above the page. Mode and style can be
/// changed on the screen.
class Issue263DatePickerWheelsScrollTestPage extends StatefulWidget {
  const Issue263DatePickerWheelsScrollTestPage({super.key});

  @override
  State<Issue263DatePickerWheelsScrollTestPage> createState() =>
      _Issue263DatePickerWheelsScrollTestPageState();
}

class _Issue263DatePickerWheelsScrollTestPageState
    extends State<Issue263DatePickerWheelsScrollTestPage> {
  final ScrollController _scroll = ScrollController();
  DateTime _value = DateTime(2026, 12, 1, 9, 41);
  CNDatePickerMode _mode = CNDatePickerMode.date;
  CNDatePickerStyle _style = CNDatePickerStyle.inline;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _format(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)} '
      '${_two(d.hour)}:${_two(d.minute)}';

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: ListenableBuilder(
                listenable: _scroll,
                builder: (context, _) {
                  final offset = _scroll.hasClients ? _scroll.offset : 0.0;
                  return Text(
                    'Scroll ${offset.toStringAsFixed(0)} · '
                    'Value ${_format(_value)}',
                  );
                },
              ),
            ),
            CupertinoSlidingSegmentedControl<CNDatePickerMode>(
              groupValue: _mode,
              children: const {
                CNDatePickerMode.date: Text('Date'),
                CNDatePickerMode.dateAndTime: Text('Date & time'),
                CNDatePickerMode.time: Text('Time'),
              },
              onValueChanged: (mode) => setState(() => _mode = mode!),
            ),
            const SizedBox(height: 8),
            CupertinoSlidingSegmentedControl<CNDatePickerStyle>(
              groupValue: _style,
              children: const {
                CNDatePickerStyle.inline: Text('Inline'),
                CNDatePickerStyle.wheels: Text('Wheels'),
                CNDatePickerStyle.compact: Text('Compact'),
              },
              onValueChanged: (style) => setState(() => _style = style!),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                child: Column(
                  children: [
                    CNDatePicker(
                      mode: _mode,
                      style: _style,
                      value: _value,
                      onChanged: (date) {
                        debugPrint('CNB263_VALUE ${_format(date)}');
                        setState(() => _value = date);
                      },
                    ),
                    for (var i = 1; i <= 20; i++)
                      SizedBox(
                        height: 50,
                        child: Center(child: Text('Row $i')),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
