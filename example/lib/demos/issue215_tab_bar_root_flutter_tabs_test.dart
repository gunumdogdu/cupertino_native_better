import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';

/// Issue #215: `CNTabBarNative` in root mode with Flutter content in more
/// than one tab.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/215
/// Reported by @LucasLau00 (the live clock and frame counter are from their
/// sample).
///
/// ### The claim
///
///  1. With Flutter content in two or more tabs (tabs with no `nativeList`
///     and no search role), switching tabs a few times leaves the selected
///     tab showing a frozen Flutter frame: the clock stops and the name and
///     colour no longer follow the selected tab, while Flutter keeps
///     drawing. With Flutter in one tab, switching stays live.
///  2. In both setups the selected Flutter tab is blank white at launch
///     until you switch away and back.
///
/// ### How this screen proves it
///
/// **3 Flutter tabs** and **1 Flutter tab** turn the bar on in root mode.
/// The Flutter content (this page) then shows which tab Flutter thinks is
/// selected, in that tab's colour, a clock that ticks every second, a frame
/// counter and an activity indicator. **Turn off** puts the app back.
///
///  * **Before (2.16.1):** right after turning it on the tab is blank
///    white; with 3 Flutter tabs, after a few switches (Calendar → Profile →
///    Calendar → Home) the clock stops and the name or colour is wrong.
///  * **After:** the selected tab always shows this page, live, from the
///    first frame.
///
/// AUTO (probe `issue215`, `FLUTTER_TABS=3` or `1`) turns the bar on,
/// switches tabs in code, turns it off and on again, and prints
/// `CNB_SHOT 215-<step>a` and `215-<step>b` 1.5 s apart: the clock must
/// differ between the two and the name must match the step.
///
/// ### `setHidden` (2.17.0, asked for in #215)
///
/// **Hide bar** hides the bar with `CNTabBarNative.setHidden`, and
/// **Full-screen page** pushes a `fullscreenDialog` route with the bar
/// hidden, showing it again on pop. **Accessory** turns the bar on with a
/// bottom accessory. While the bar is hidden it and the accessory are gone
/// in every tab, and the insets line shows the bottom padding without the
/// bar (34 on an iPhone with a home indicator, 83 with the bar).
///
/// AUTO with `SCENARIO=hide` hides and shows the bar, animated and not,
/// across a tab switch, around the full-screen page, and across `disable()`
/// and `enable()`, printing `CNB_SHOT 215h-<step>`.
class Issue215TabBarRootFlutterTabsTestPage extends StatefulWidget {
  /// Creates the page.
  const Issue215TabBarRootFlutterTabsTestPage({
    super.key,
    this.autoCycle = false,
    this.autoFlutterTabs = 3,
    this.autoScenario = 'switch',
  });

  /// Turns the bar on and switches tabs by itself, printing `CNB_SHOT`.
  final bool autoCycle;

  /// How many tabs host Flutter content in the AUTO run.
  final int autoFlutterTabs;

  /// `switch` (#215's tab switches) or `hide` (`setHidden`).
  final String autoScenario;

  @override
  State<Issue215TabBarRootFlutterTabsTestPage> createState() =>
      _Issue215TabBarRootFlutterTabsTestPageState();
}

const _names = ['Home', 'Calendar', 'Profile'];
const _symbols = ['house', 'calendar', 'person'];
const _colors = [
  CupertinoColors.systemGreen,
  CupertinoColors.systemBlue,
  CupertinoColors.systemOrange,
];

class _Issue215TabBarRootFlutterTabsTestPageState
    extends State<Issue215TabBarRootFlutterTabsTestPage> {
  int _index = 0;
  int _frames = 0;
  int? _flutterTabs;
  bool _barHidden = false;
  bool _accessory = false;
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPersistentFrameCallback((_) => _frames++);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    if (widget.autoCycle) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(widget.autoScenario == 'hide' ? _runHide() : _run()),
      );
    }
  }

  @override
  void dispose() {
    _ticker.cancel();
    if (_flutterTabs != null) unawaited(CNTabBarNative.disable());
    super.dispose();
  }

  Future<void> _enable(int flutterTabs) async {
    setState(() {
      _index = 0;
      _flutterTabs = flutterTabs;
      _barHidden = false;
    });
    await CNTabBarNative.enable(
      asRoot: true,
      showCloseButton: false,
      minimizeBehavior: CNTabMinimizeBehavior.never,
      bottomAccessory: _accessory
          ? CNTabAccessory(
              text: 'Now playing',
              sfSymbol: CNSymbol('music.note'),
            )
          : null,
      onTabSelected: (i) {
        debugPrint('CNB_215 onTabSelected $i (frames $_frames)');
        if (mounted) setState(() => _index = i);
      },
      onDismissed: () {
        if (mounted) setState(() => _flutterTabs = null);
      },
      tabs: [
        for (var i = 0; i < _names.length; i++)
          CNTab(
            title: _names[i],
            sfSymbol: CNSymbol(_symbols[i]),
            nativeList: i < flutterTabs
                ? null
                : CNNativeList(
                    items: [
                      for (var r = 1; r <= 5; r++)
                        CNListItem(title: '${_names[i]} row $r'),
                    ],
                  ),
          ),
      ],
    );
  }

  Future<void> _disable() async {
    await CNTabBarNative.disable();
    if (mounted) setState(() => _flutterTabs = null);
  }

  Future<void> _setHidden(bool hidden, {bool animated = true}) async {
    setState(() => _barHidden = hidden);
    await CNTabBarNative.setHidden(hidden, animated: animated);
  }

  /// A full-screen page hides the bar, as `hidesBottomBarWhenPushed` would.
  Future<void> _openFullScreen() async {
    unawaited(CNTabBarNative.setHidden(true));
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullScreenPage(insets: _insets, clock: () => _clock),
      ),
    );
    // Back to what the switch says.
    unawaited(CNTabBarNative.setHidden(_barHidden));
  }

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  Future<void> _shotPair(String step) async {
    final insets = mounted ? _insets(context) : '';
    debugPrint('CNB_SHOT 215-${step}a ${_names[_index]} $_clock $insets');
    await _wait(1500);
    debugPrint('CNB_SHOT 215-${step}b ${_names[_index]} $_clock');
    await _wait(700);
  }

  Future<void> _run() async {
    await _wait(1500);
    await _enable(widget.autoFlutterTabs);
    await _wait(1200);
    await _shotPair('launch');
    // The reporter's order, then a few more, ending on each tab once.
    const steps = [1, 2, 1, 0, 2, 0, 1];
    for (var s = 0; s < steps.length; s++) {
      final tab = steps[s];
      // A native-list tab shows no Flutter content: just switch through it.
      await CNTabBarNative.setSelectedIndex(tab);
      await _wait(600);
      if (tab < widget.autoFlutterTabs) {
        await _shotPair('s$s-${_names[tab].toLowerCase()}');
      }
    }
    // Off and on again: the app is live after each.
    await _disable();
    await _wait(800);
    await _shotPair('off');
    await _enable(widget.autoFlutterTabs);
    await _wait(1200);
    await _shotPair('again');
    await CNTabBarNative.setSelectedIndex(1);
    await _wait(600);
    if (widget.autoFlutterTabs > 1) await _shotPair('again-calendar');
    await _disable();
    await _wait(800);
    debugPrint('CNB_SHOT 215-done');
  }

  Future<void> _runHide() async {
    void shot(String step) => debugPrint(
      'CNB_SHOT 215h-$step ${_names[_index]} $_clock '
      '${mounted ? _insets(context) : ''}',
    );
    await _wait(1500);
    setState(() => _accessory = true);
    await _enable(widget.autoFlutterTabs);
    await _wait(1500);
    shot('shown');
    await _wait(700);
    unawaited(_setHidden(true));
    await _wait(120);
    shot('hiding');
    await _wait(1200);
    shot('hidden');
    await _wait(700);
    // Another tab while hidden: still hidden.
    await CNTabBarNative.setSelectedIndex(1);
    await _wait(900);
    shot('hidden-calendar');
    await _wait(700);
    unawaited(_setHidden(false));
    await _wait(120);
    shot('showing');
    await _wait(1200);
    shot('shown-calendar');
    await _wait(700);
    await _setHidden(true, animated: false);
    await _wait(250);
    shot('hidden-instant');
    await _wait(700);
    await _setHidden(false, animated: false);
    await _wait(250);
    shot('shown-instant');
    await _wait(700);
    // The full-screen page, as a NavigatorObserver would do it.
    unawaited(_openFullScreen());
    await _wait(250);
    shot('page-opening');
    await _wait(1200);
    shot('page');
    await _wait(700);
    if (mounted) Navigator.of(context).pop();
    await _wait(250);
    shot('page-closing');
    await _wait(1200);
    shot('back');
    await _wait(700);
    // Hidden when turned off: visible again after enable().
    await _setHidden(true);
    await _wait(900);
    await _disable();
    await _wait(900);
    shot('off');
    await _wait(700);
    await _enable(widget.autoFlutterTabs);
    await _wait(1500);
    shot('again');
    await _wait(700);
    await _disable();
    await _wait(800);
    debugPrint('CNB_SHOT 215h-done');
  }

  /// Flutter's safe-area insets: the same in every tab and at launch.
  String _insets(BuildContext context) {
    final p = MediaQuery.viewPaddingOf(context);
    return 'insets top ${p.top.round()} bottom ${p.bottom.round()} '
        'left ${p.left.round()} right ${p.right.round()}';
  }

  String get _clock {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final on = _flutterTabs != null;
    return CupertinoPageScaffold(
      backgroundColor: on
          ? _colors[_index].withValues(alpha: 0.25)
          : CupertinoColors.systemGroupedBackground,
      navigationBar: on
          ? null
          : const CupertinoNavigationBar(
              middle: Text('#215 Root mode, Flutter tabs'),
            ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (on) ...[
                Text(
                  'Flutter thinks: ${_names[_index]}',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Text(_clock, style: const TextStyle(fontSize: 48)),
                const SizedBox(height: 8),
                Text('frames $_frames'),
                Text(_insets(context)),
                const SizedBox(height: 24),
                const CupertinoActivityIndicator(radius: 16),
                const SizedBox(height: 24),
                Text(
                  '$_flutterTabs Flutter tab${_flutterTabs == 1 ? '' : 's'}.\n'
                  'If the clock stops or the name/colour\n'
                  "doesn't match the selected tab, it's stuck.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Hide bar'),
                    const SizedBox(width: 12),
                    CupertinoSwitch(
                      value: _barHidden,
                      onChanged: (v) => _setHidden(v),
                    ),
                  ],
                ),
                CupertinoButton(
                  onPressed: _openFullScreen,
                  child: const Text('Full-screen page'),
                ),
                CupertinoButton.filled(
                  onPressed: _disable,
                  child: const Text('Turn off'),
                ),
              ] else ...[
                Text(_clock, style: const TextStyle(fontSize: 32)),
                Text('frames $_frames'),
                const SizedBox(height: 24),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'Turns on CNTabBarNative in root mode. Switch tabs a few '
                    'times: the selected tab must always show this page, '
                    'live, including right after turning it on.',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                CupertinoButton.filled(
                  onPressed: () => _enable(3),
                  child: const Text('3 Flutter tabs'),
                ),
                const SizedBox(height: 12),
                CupertinoButton(
                  onPressed: () => _enable(1),
                  child: const Text('1 Flutter tab'),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Accessory'),
                    const SizedBox(width: 12),
                    CupertinoSwitch(
                      value: _accessory,
                      onChanged: (v) => setState(() => _accessory = v),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What `hidesBottomBarWhenPushed` would give: the whole screen.
class _FullScreenPage extends StatefulWidget {
  const _FullScreenPage({required this.insets, required this.clock});

  final String Function(BuildContext) insets;
  final String Function() clock;

  @override
  State<_FullScreenPage> createState() => _FullScreenPageState();
}

class _FullScreenPageState extends State<_FullScreenPage> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: CupertinoColors.white);
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.black,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: CupertinoButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ),
            const Spacer(),
            Text(
              'Full-screen page',
              style: white.copyWith(fontSize: 28, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Text(widget.clock(), style: white.copyWith(fontSize: 40)),
            Text(widget.insets(context), style: white),
            const Spacer(),
            // Touches the bottom of the safe area: under where the bar was.
            Container(
              height: 44,
              color: CupertinoColors.systemYellow,
              alignment: Alignment.center,
              child: const Text('bottom of the safe area'),
            ),
          ],
        ),
      ),
    );
  }
}
