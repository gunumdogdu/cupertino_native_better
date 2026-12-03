import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #218: `CNSwitch` drawn off its row after a fast fling.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/218
/// Reported by @IzLionel.
///
/// ### The claim
///
/// In a scrolling list, after a fast fling a `CNSwitch` sits about 17 pt
/// above its row (after a fling that carried it past the bottom of the
/// screen) or about 30 pt below it (past the top), until the next scroll.
/// A slow drag never shows it. The text in the same row stays in place.
///
/// ### How this screen proves it
///
/// The list has switch rows (on, so the pill is coloured), two `CNStepper`
/// rows and a `CNSlider`, a `CNSegmentedControl` and a `CNButton` row among
/// plain rows, three screens tall. It runs under the navigation bar, the
/// status bar and the home indicator. Behind each control a red
/// line runs through the row's centre: on a correct row the control sits on
/// the line, centred.
///
///  * **Before:** fling the list hard so a switch row comes to rest
///    mid-screen: the switch sits above or below the red line.
///  * **After:** every control stays centred on its line, after any fling.
///
/// **Fling down**, **Fling up** and **Slow scroll** move the list in code,
/// with the velocity of a fast swipe or slowly.
///
/// AUTO (probe `issue218`) flings the list down and up, to the middle and to
/// the ends, and scrolls it slowly. After each step it waits for the list to
/// settle, then prints each control's expected centre
/// in logical pixels (`CNB_RECT 218-<step> <id> <x> <y>`) and
/// `CNB_SHOT 218-<step>`.
class Issue218SwitchFlingOffsetTestPage extends StatefulWidget {
  /// Creates the page.
  const Issue218SwitchFlingOffsetTestPage({
    super.key,
    this.autoCycle = false,
    this.reportScrollEnds = false,
  });

  /// Runs the automatic fling sequence.
  final bool autoCycle;

  /// Prints the controls' expected centres (`CNB_RECT 218-touch<n>`) and
  /// `CNB_SHOT 218-touch<n>` each time a scroll comes to rest, for flings
  /// made with real touches.
  final bool reportScrollEnds;

  @override
  State<Issue218SwitchFlingOffsetTestPage> createState() =>
      _Issue218SwitchFlingOffsetTestPageState();
}

const int _rowCount = 36;
const double _rowHeight = 56;

enum _Kind { toggle, stepper, slider, segmented, button }

/// The rows that hold a native control, by index.
const Map<int, _Kind> _controls = {
  4: _Kind.toggle,
  6: _Kind.slider,
  9: _Kind.toggle,
  12: _Kind.stepper,
  15: _Kind.toggle,
  18: _Kind.segmented,
  21: _Kind.toggle,
  24: _Kind.stepper,
  27: _Kind.toggle,
  30: _Kind.button,
  33: _Kind.toggle,
};

class _Issue218SwitchFlingOffsetTestPageState
    extends State<Issue218SwitchFlingOffsetTestPage> {
  final ScrollController _controller = ScrollController();
  final Map<int, GlobalKey> _keys = {
    for (final i in _controls.keys) i: GlobalKey(),
  };
  final Map<int, bool> _switches = {for (final i in _controls.keys) i: true};
  final Map<int, double> _values = {for (final i in _controls.keys) i: 5};
  final Map<int, int> _segments = {for (final i in _controls.keys) i: 0};
  String _status = 'Fling the list hard, then check the switches.';

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
    if (widget.reportScrollEnds) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _position.isScrollingNotifier.addListener(_scrollingChanged);
      });
    }
  }

  int _scrollEnds = 0;
  Timer? _settleTimer;

  void _scrollingChanged() {
    _settleTimer?.cancel();
    if (_position.isScrollingNotifier.value) return;
    _settleTimer = Timer(const Duration(milliseconds: 700), () {
      _scrollEnds++;
      _report('touch${_scrollEnds.toString().padLeft(2, '0')}');
    });
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  ScrollPositionWithSingleContext get _position =>
      _controller.position as ScrollPositionWithSingleContext;

  /// Flings the list as a fast swipe does: [velocity] in logical pixels per
  /// second, positive towards the end of the list.
  Future<void> _fling(double velocity) async {
    _position.goBallistic(velocity);
    await _settle();
  }

  Future<void> _slow(double by) async {
    final target = (_position.pixels + by).clamp(
      0.0,
      _position.maxScrollExtent,
    );
    await _controller.animateTo(
      target,
      duration: const Duration(seconds: 2),
      curve: Curves.linear,
    );
    await _settle();
  }

  Future<void> _settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    while (_position.isScrollingNotifier.value) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  void _report(String step) {
    for (final entry in _keys.entries) {
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final c = box.localToGlobal(box.size.center(Offset.zero));
      final kind = switch (_controls[entry.key]!) {
        _Kind.toggle => 'sw',
        _Kind.stepper => 'st',
        _Kind.slider => 'sl',
        _Kind.segmented => 'sg',
        _Kind.button => 'bt',
      };
      debugPrint(
        'CNB_RECT 218-$step $kind${entry.key} '
        '${c.dx.toStringAsFixed(1)} ${c.dy.toStringAsFixed(1)}',
      );
    }
    debugPrint('CNB_SHOT 218-$step');
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    _report('00start');
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    // Positive is towards the end of the list. A fling stops mid-list or at
    // an end; a number is a slow scroll by that many points.
    const steps = <(String, double, bool)>[
      ('01down', 1500, true),
      ('02down', 1500, true),
      ('03up', -1500, true),
      ('04up', -1500, true),
      ('05down', 2800, true),
      ('06up', -2800, true),
      ('07slow', 300, false),
      ('08slow', 300, false),
      ('09slow', -300, false),
      ('10down', 1200, true),
      ('11up', -1200, true),
      ('12down', 2000, true),
      ('13slow', -200, false),
      ('14up', -4500, true),
    ];
    for (final (tag, amount, fling) in steps) {
      if (fling) {
        await _fling(amount);
      } else {
        await _slow(amount);
      }
      _report(tag);
      // Time for the screenshot before the list moves again.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    }
    debugPrint('CNB_DONE 218');
  }

  Widget _control(int i) {
    final Widget control = switch (_controls[i]!) {
      _Kind.toggle => CNSwitch(
        value: _switches[i]!,
        onChanged: (v) => setState(() => _switches[i] = v),
      ),
      _Kind.stepper => CNStepper(
        value: _values[i]!,
        min: 0,
        max: 10,
        onChanged: (v) => setState(() => _values[i] = v),
      ),
      _Kind.slider => SizedBox(
        width: 170,
        child: CNSlider(
          value: _values[i]!,
          min: 0,
          max: 10,
          onChanged: (v) => setState(() => _values[i] = v),
        ),
      ),
      _Kind.segmented => SizedBox(
        width: 170,
        child: CNSegmentedControl(
          labels: const ['One', 'Two', 'Three'],
          selectedIndex: _segments[i]!,
          onValueChanged: (v) => setState(() => _segments[i] = v),
        ),
      ),
      _Kind.button => CNButton(label: 'Button', onPressed: () {}),
    };
    return Stack(
      alignment: Alignment.center,
      children: [
        // The row's centre line, behind the control.
        Positioned(
          left: -16,
          right: -16,
          child: Container(height: 2, color: CupertinoColors.systemRed),
        ),
        KeyedSubtree(key: _keys[i], child: control),
      ],
    );
  }

  Widget _row(BuildContext context, int i) {
    final kind = _controls[i];
    final native = kind != null;
    final label = switch (kind) {
      _Kind.toggle => 'Switch row $i',
      _Kind.stepper => 'Stepper $i (${_values[i]!.round()})',
      _Kind.slider => 'Slider $i',
      _Kind.segmented => 'Segments $i',
      _Kind.button => 'Button $i',
      null => 'Row $i',
    };
    return Container(
      height: _rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground.resolveFrom(context),
        border: Border(
          bottom: BorderSide(
            color: CupertinoColors.separator.resolveFrom(context),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: native ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (native) _control(i),
        ],
      ),
    );
  }

  Widget _header() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            _status,
            style: const TextStyle(fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              onPressed: () async {
                await _fling(2800);
                setState(() => _status = 'Fling down: settled.');
              },
              child: const Text('Fling down'),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              onPressed: () async {
                await _fling(-2800);
                setState(() => _status = 'Fling up: settled.');
              },
              child: const Text('Fling up'),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              onPressed: () async {
                await _slow(300);
                setState(() => _status = 'Slow scroll: settled.');
              },
              child: const Text('Slow scroll'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // The list runs under the translucent navigation bar, the status bar
    // and the home indicator, so the rows pass through both safe areas.
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#218: Switch after a fling'),
      ),
      child: CustomScrollView(
        controller: _controller,
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            sliver: SliverToBoxAdapter(child: _header()),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(_row, childCount: _rowCount),
          ),
        ],
      ),
    );
  }
}
