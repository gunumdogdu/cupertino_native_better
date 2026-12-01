import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';

/// Issue #205: during a push or pop of an opaque route, Flutter content the
/// pushed page paints after one of its native views isn't painted while the
/// page under it keeps two or more native views live.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/205
/// Reported by @Ashhad08 (PR #206).
///
/// ### The claim
///
/// An opaque route (`CupertinoPageRoute`) shows the page under it while it
/// slides in or out. The engine cuts the span between that page's native
/// views out of the base Flutter layer (#192's mechanism), and
/// `CNSliceBridge` only bridged non-opaque routes. So the boxes page B
/// paints after its `CNButton` counter vanish for the whole transition and
/// come back when it ends.
///
/// ### How this screen proves it
///
/// This page is page A: a `CNPopupMenuButton` in the navigation bar and a
/// full-width `CNSlider` at the bottom, both with `autoHideOnModal: false`.
/// Page B, pushed with a slowed `CupertinoPageRoute`, has a blue box with a
/// `CNButton` counter, then a magenta box, a green bar and a yellow box
/// painted after it.
///
/// "Ten switches on B" adds ten `CNSwitch` rows to page B, each followed by
/// a cyan bar: then most of what B paints comes after a native view other
/// than its last. "Open sheet" opens a sheet with three switches, a box
/// after each (#192's case with more than one native view in the modal).
///
/// AUTO pushes B over 10 s (`push1` to `push6`, `midpush` is the third),
/// holds a real edge swipe back at about a third of the width (synthetic
/// touches through the route's own back gesture), lets it go so it settles
/// back, pops B over 10 s, then opens the sheet. It prints
/// `CNB_SHOT 205-<step>` after each step, and `CNB_TIMING205` with the
/// frame times of the push: each native view that bridges costs the
/// engine one overlay while the route moves.
///
///  * **Before (2.14.0):** the magenta, green and yellow boxes are missing
///    during the push, the swipe and the pop; they're there once B is at
///    rest.
///  * **PR #206 as submitted:** fixed for this B, but with the ten switches
///    the boxes and most cyan bars are still missing during the push. The
///    in-place draw is painted once, when B is still off screen, and moves
///    with B.
///  * **After:** every box and bar is painted at every step, in the sheet
///    too.
///
/// ### Native views under a clip (follow-up)
///
/// @LucasLau00 found that content still went missing when B's native views
/// sit inside a clip: an `AppBar` (it clips its toolbar), a scroll view, a
/// `Container` with a clip, and a horizontally scrolling row of native
/// chips that has to keep its clip. The hairline drawn after a native view
/// is clipped too, so it no longer reaches page A's native views.
///
/// **Clip on B** picks the case (dart-define `CLIP=rect` or `CLIP=chips`
/// for AUTO). Both add a native **Done** button at the end of B, so the
/// yellow box sits between two native views, as a title between an app
/// bar's back button and its actions does:
///
///  * **ClipRect:** the blue box with its counter is inside a `ClipRect`.
///  * **Chip row:** a horizontally scrolling row of glass `CNButton`s,
///    with its clip, comes before the yellow box.
///
///  * **Before (2.16.0):** the yellow box is missing during the push, the
///    swipe and the pop (and the magenta and green boxes with ClipRect).
///  * **After:** every box is painted at every step. An empty native view
///    that covers the screen now goes right before each native view while
///    it bridges; the engine measures it without its clips.
enum Issue205Clip {
  /// No clip around B's native views.
  none,

  /// The counter inside a `ClipRect`.
  rect,

  /// A horizontally scrolling row of native chips.
  chips,
}

class Issue205OpaqueRouteSliceTestPage extends StatefulWidget {
  /// Creates the #205 test page.
  const Issue205OpaqueRouteSliceTestPage({
    super.key,
    this.autoCycle = false,
    this.many = false,
    this.clip = Issue205Clip.none,
  });

  /// Pushes, swipes and pops page B and opens the sheet by itself, printing
  /// `CNB_SHOT`.
  final bool autoCycle;

  /// Starts with the ten `CNSwitch` rows on page B.
  final bool many;

  /// Starts with B's native views under this clip.
  final Issue205Clip clip;

  @override
  State<Issue205OpaqueRouteSliceTestPage> createState() =>
      _Issue205OpaqueRouteSliceTestPageState();
}

class _Issue205OpaqueRouteSliceTestPageState
    extends State<Issue205OpaqueRouteSliceTestPage> {
  double _value = 0.5;
  late bool _many = widget.many;
  late Issue205Clip _clip = widget.clip;

  final List<FrameTiming> _timings = [];
  bool _recording = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) {
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
      unawaited(_run());
    }
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    if (_recording) _timings.addAll(timings);
  }

  void _record() {
    _timings.clear();
    _recording = true;
  }

  void _report(String tag) {
    _recording = false;
    if (_timings.isEmpty) return;
    double ms(Duration d) => d.inMicroseconds / 1000;
    final raster = _timings.map((t) => ms(t.rasterDuration)).toList()..sort();
    final build = _timings.map((t) => ms(t.buildDuration)).toList()..sort();
    final mean = raster.reduce((a, b) => a + b) / raster.length;
    debugPrint(
      'CNB_TIMING205 $tag frames=${raster.length} '
      'raster mean=${mean.toStringAsFixed(2)} '
      'p90=${raster[(raster.length * 0.9).floor()].toStringAsFixed(2)} '
      'max=${raster.last.toStringAsFixed(2)} '
      'build p90=${build[(build.length * 0.9).floor()].toStringAsFixed(2)}',
    );
  }

  Route<void> _route(Duration duration) => _SlowPageRoute(
    duration: duration,
    builder: (_) => _PageB(many: _many, clip: _clip),
  );

  Future<void> _openSheet() => showCupertinoModalPopup<void>(
    context: context,
    builder: (_) => const _Sheet(),
  );

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  void _shot(String tag) {
    if (mounted) debugPrint('CNB_SHOT 205-$tag');
  }

  Future<void> _run() async {
    await _wait(2500);
    if (!mounted) return;
    _shot('rest');
    await _wait(2000);
    if (!mounted) return;

    final navigator = Navigator.of(context);
    final size = MediaQuery.sizeOf(context);
    _record();
    unawaited(navigator.push(_route(const Duration(seconds: 10))));
    for (var i = 1; i <= 6; i++) {
      await _wait(1400);
      _shot(i == 3 ? 'midpush' : 'push$i');
    }
    await _wait(1600);
    _report('push');
    await _wait(2000);
    _shot('pushed');
    _record();
    await _wait(2500);
    _report('rest');

    // A real back swipe: touches from the left edge go through the route's
    // own back gesture, which sets the controller's value while dragged.
    await _swipe(from: Offset(6, size.height * 0.75), dx: size.width * 0.35);
    _shot('midswipe');
    await _wait(2500);
    _release(Offset(6 + size.width * 0.35, size.height * 0.75));
    await _wait(2500);
    _shot('swipeback');
    await _wait(2500);

    navigator.pop();
    await _wait(2000);
    _shot('midpop');
    await _wait(10000);
    _shot('popped');

    if (!mounted) return;
    unawaited(_openSheet());
    await _wait(3000);
    _shot('sheet');
    await _wait(1500);
    navigator.pop();
  }

  static const int _pointer = 20500;
  final Stopwatch _clock = Stopwatch()..start();

  void _send(PointerEvent event) =>
      GestureBinding.instance.handlePointerEvent(event);

  Future<void> _swipe({required Offset from, required double dx}) async {
    _send(
      PointerDownEvent(
        pointer: _pointer,
        timeStamp: _clock.elapsed,
        position: from,
      ),
    );
    const steps = 20;
    var position = from;
    for (var i = 0; i < steps; i++) {
      await _wait(16);
      final delta = Offset(dx / steps, 0);
      position += delta;
      _send(
        PointerMoveEvent(
          pointer: _pointer,
          timeStamp: _clock.elapsed,
          position: position,
          delta: delta,
        ),
      );
    }
    // Held still, so the release has no fling velocity.
    await _wait(1500);
  }

  void _release(Offset at) => _send(
    PointerUpEvent(pointer: _pointer, timeStamp: _clock.elapsed, position: at),
  );

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('#205 Page A'),
        trailing: CNPopupMenuButton(
          buttonLabel: 'Menu',
          height: 30,
          shrinkWrap: true,
          autoHideOnModal: false,
          items: const [
            CNPopupMenuItem(label: 'One'),
            CNPopupMenuItem(label: 'Two'),
          ],
          onSelected: (_) {},
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Two native views stay live here: the menu above and the '
                'slider below. Push page B: the coloured boxes and bars it '
                'paints after its native views must stay on screen while it '
                'slides in, while you swipe it back, and while it slides '
                'out. The same goes for the boxes in the sheet.',
              ),
            ),
            const SizedBox(height: 16),
            CupertinoButton.filled(
              onPressed: () => Navigator.of(
                context,
              ).push(_route(const Duration(seconds: 3))),
              child: const Text('Push page B (3 s)'),
            ),
            const SizedBox(height: 8),
            CupertinoButton(
              onPressed: _openSheet,
              child: const Text('Open sheet'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(child: Text('Ten switches on B')),
                  CupertinoSwitch(
                    value: _many,
                    onChanged: (v) => setState(() => _many = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text('Clip on B'),
            const SizedBox(height: 6),
            CupertinoSlidingSegmentedControl<Issue205Clip>(
              groupValue: _clip,
              onValueChanged: (v) => setState(() => _clip = v ?? _clip),
              children: const {
                Issue205Clip.none: Text('None'),
                Issue205Clip.rect: Text('ClipRect'),
                Issue205Clip.chips: Text('Chip row'),
              },
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: CNSlider(
                value: _value,
                autoHideOnModal: false,
                onChanged: (v) => setState(() => _value = v),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A `CupertinoPageRoute` (opaque, with the back swipe) slowed down.
class _SlowPageRoute extends CupertinoPageRoute<void> {
  _SlowPageRoute({required this.duration, required super.builder});

  final Duration duration;

  @override
  Duration get transitionDuration => duration;
}

/// Page B: a blue box with a native counter, then boxes painted after it.
class _PageB extends StatefulWidget {
  const _PageB({required this.many, required this.clip});

  final bool many;
  final Issue205Clip clip;

  @override
  State<_PageB> createState() => _PageBState();
}

class _PageBState extends State<_PageB> {
  final List<bool> _on = List.filled(10, true);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _clipped(
            widget.clip == Issue205Clip.rect,
            SizedBox(
              height: 360,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(color: const Color(0xFF0000FF)),
                  ),
                  // The native view, painted before the boxes below.
                  Positioned(
                    right: 15,
                    bottom: 16,
                    child: IgnorePointer(
                      child: CNButton(
                        label: '1/20',
                        onPressed: () {},
                        autoHideOnModal: false,
                        config: const CNButtonConfig(
                          interaction: false,
                          shrinkWrap: true,
                          minHeight: 25,
                          labelFontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 15,
                    bottom: 16,
                    child: Container(
                      width: 90,
                      height: 24,
                      color: const Color(0xFFFF00FF),
                    ),
                  ),
                  Positioned(
                    left: 15,
                    bottom: 56,
                    child: Container(
                      width: 110,
                      height: 10,
                      color: const Color(0xFF00FF00),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.clip == Issue205Clip.chips)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
              child: Row(
                children: [
                  for (final label in [
                    'All',
                    'Recent',
                    'Shared',
                    'Saved',
                    'Archived',
                    'Drafts',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: CNButton(
                        label: label,
                        onPressed: () {},
                        autoHideOnModal: false,
                        config: const CNButtonConfig(
                          style: CNButtonStyle.glass,
                          shrinkWrap: true,
                          minHeight: 32,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Container(
              width: 120,
              height: 30,
              color: const Color(0xFFFFFF00),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: CupertinoButton.filled(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Pop'),
            ),
          ),
          if (widget.many)
            for (var i = 0; i < _on.length; i++)
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 6, 15, 0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 51,
                      height: 31,
                      child: CNSwitch(
                        value: _on[i],
                        height: 31,
                        autoHideOnModal: false,
                        onChanged: (v) => setState(() => _on[i] = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 60,
                      height: 14,
                      color: const Color(0xFF00FFFF),
                    ),
                  ],
                ),
              ),
          // A native view after the yellow box: it sits between two.
          if (widget.clip != Issue205Clip.none)
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
              child: CNButton(
                label: 'Done',
                onPressed: () {},
                autoHideOnModal: false,
                config: const CNButtonConfig(
                  style: CNButtonStyle.glass,
                  shrinkWrap: true,
                  minHeight: 32,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _clipped(bool clip, Widget child) =>
      clip ? ClipRect(child: child) : child;
}

/// A sheet with three native switches, each followed by a box.
class _Sheet extends StatefulWidget {
  const _Sheet();

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  final List<bool> _on = [true, false, true];

  static const _colors = [
    Color(0xFFFF00FF),
    Color(0xFF00FF00),
    Color(0xFFFFFF00),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFFFFFF),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _on.length; i++) ...[
            SizedBox(
              width: 51,
              height: 31,
              child: CNSwitch(
                value: _on[i],
                height: 31,
                onChanged: (v) => setState(() => _on[i] = v),
              ),
            ),
            const SizedBox(height: 8),
            Container(width: 120, height: 24, color: _colors[i]),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
