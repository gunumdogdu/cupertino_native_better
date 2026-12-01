import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Issue #205 follow-up: native views inside a clip lose the content painted
/// after them while a page slides.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/205
/// Reported by @LucasLau00 (this sample is theirs), diagnosed with
/// @Ashhad08.
///
/// ### The claim
///
/// Material's `AppBar` clips its toolbar, scroll views clip by default, and
/// a horizontally scrolling row of chips has to keep its clip. The hairline
/// `CNSliceBridge` draws after a native view is clipped with it, so it no
/// longer reaches the native views of the page underneath. During a push,
/// a pop or a back swipe, a block in the page colour covers what a page
/// paints after a native view in its app bar (its title), and with the chip
/// row, what comes after the row. At the very end of a held back swipe, a
/// strip of the sliding page's app bar left of its back button goes
/// missing too.
///
/// ### How this screen proves it
///
/// The switches on Home start as the app would have them: **AppBar
/// clipBehavior: Clip.none** off (the app bar clips) and a solid app bar
/// colour. **Chip row** adds a horizontally scrolling row of glass
/// `CNButton`s to the top of the list pages.
///
/// Home → Lanterns, then swipe back slowly and hold, halfway and almost all
/// the way; Lanterns → any row → **View all**; Lanterns → **+**.
///
///  * **Before (2.16.0):** the title of the incoming page is missing or cut
///    early in the push, the list under the chip row is covered by a block
///    in the page colour, and a strip of the app bar is missing at the end
///    of a held swipe.
///  * **After:** both pages are drawn in full in every frame, with or
///    without the clips.
///
/// AUTO (probe `issue205b`) pushes Lanterns over 8 s and holds a back
/// swipe, printing `CNB_SHOT 205b-<step>`.
class Issue205StackedPagesBlockTestPage extends StatelessWidget {
  /// Creates the page.
  const Issue205StackedPagesBlockTestPage({
    super.key,
    this.autoCycle = false,
    this.clipNone = false,
    this.chips = false,
  });

  /// Pushes and swipes by itself, printing `CNB_SHOT`.
  final bool autoCycle;

  /// Starts with `clipBehavior: Clip.none` on the app bars.
  final bool clipNone;

  /// Starts with the chip row on the list pages.
  final bool chips;

  @override
  Widget build(BuildContext context) {
    _clipNone.value = clipNone;
    _chips.value = chips;
    _autoCycle = autoCycle;
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: _accent),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {TargetPlatform.iOS: CupertinoPageTransitionsBuilder()},
        ),
      ),
      child: HeroControllerScope.none(
        child: Navigator(
          observers: [CNTabBarRouteObserver()],
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => const _Shell()),
        ),
      ),
    );
  }
}

final _clipNone = ValueNotifier<bool>(false);
final _solidBar = ValueNotifier<bool>(true);
final _chips = ValueNotifier<bool>(false);
bool _autoCycle = false;

/// The transition time while AUTO runs, so screenshots land mid-way.
Duration? _slow;

class _Route extends MaterialPageRoute<void> {
  _Route({required super.builder});

  @override
  Duration get transitionDuration => _slow ?? super.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      _slow ?? super.reverseTransitionDuration;
}

const _pageColor = Color(0xFFF2F2F7);
const _accent = Color(0xFF0B5A2E);

void _push(BuildContext context, WidgetBuilder builder) {
  Navigator.of(context).push(_Route(builder: builder));
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (_autoCycle) unawaited(_run());
  }

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  void _shot(String tag) {
    if (mounted) debugPrint('CNB_SHOT 205b-$tag');
  }

  static const int _pointer = 20501;
  final Stopwatch _clock = Stopwatch()..start();
  Offset _at = Offset.zero;

  void _send(PointerEvent event) =>
      GestureBinding.instance.handlePointerEvent(event);

  Future<void> _dragTo(Offset to) async {
    const steps = 20;
    final delta = (to - _at) / steps.toDouble();
    for (var i = 0; i < steps; i++) {
      await _wait(16);
      _at += delta;
      _send(
        PointerMoveEvent(
          pointer: _pointer,
          timeStamp: _clock.elapsed,
          position: _at,
          delta: delta,
        ),
      );
    }
  }

  /// Pushes Lanterns slowly, then holds a real back swipe (synthetic
  /// touches through the route's own back gesture) near its end.
  Future<void> _run() async {
    await _wait(2500);
    if (!mounted) return;
    _shot('rest');
    final size = MediaQuery.sizeOf(context);
    _slow = const Duration(seconds: 8);
    _push(context, (_) => const _ListPage(name: 'Lanterns'));
    for (final (ms, tag) in [
      (1200, 'push1'),
      (1600, 'push2'),
      (1600, 'midpush'),
      (1600, 'push4'),
    ]) {
      await _wait(ms);
      _shot(tag);
    }
    await _wait(4000);
    _shot('pushed');
    await _wait(1500);
    _slow = null;

    final y = size.height * 0.6;
    _at = Offset(6, y);
    _send(
      PointerDownEvent(
        pointer: _pointer,
        timeStamp: _clock.elapsed,
        position: _at,
      ),
    );
    await _dragTo(Offset(size.width * 0.5, y));
    await _wait(1500);
    _shot('midswipe');
    await _wait(1500);
    await _dragTo(Offset(size.width - 56, y));
    await _wait(1500);
    _shot('endswipe');
    await _wait(1500);
    await _dragTo(Offset(size.width * 0.3, y));
    await _wait(1500);
    _send(
      PointerUpEvent(
        pointer: _pointer,
        timeStamp: _clock.elapsed,
        position: _at,
      ),
    );
    await _wait(2500);
    _shot('back');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageColor,
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: const [_HomeTab(), _CalendarTab()],
      ),
      bottomNavigationBar: CNTabBar(
        autoHideOnModal: false,
        autoHideOnPageTransition: false,
        iconSize: 18,
        items: const [
          CNTabBarItem(
            icon: CNSymbol('house'),
            activeIcon: CNSymbol('house.fill'),
          ),
          CNTabBarItem(icon: CNSymbol('calendar')),
        ],
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.children,
    this.leading,
    this.actions = const [],
    this.fab,
    this.bottom,
  });

  final String title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? fab;
  final Widget? bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    return ListenableBuilder(
      listenable: Listenable.merge([_clipNone, _solidBar, _chips]),
      builder: (context, _) => _scaffold(context, top),
    );
  }

  Widget _scaffold(BuildContext context, double top) {
    return Scaffold(
      backgroundColor: _pageColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: _solidBar.value ? _accent : Colors.transparent,
        foregroundColor: _solidBar.value ? Colors.white : null,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        clipBehavior: _clipNone.value ? Clip.none : null,
        leadingWidth: 64,
        leading: leading == null ? null : Center(child: leading),
        title: Text(title),
        actions: [
          for (final a in actions) ...[a, const SizedBox(width: 8)],
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, top, 16, 140),
            children: children,
          ),
          if (bottom != null)
            Positioned(
              left: 30,
              right: 30,
              bottom: 20,
              child: SafeArea(top: false, child: bottom!),
            ),
        ],
      ),
      floatingActionButton: fab,
    );
  }
}

Widget _icon(String symbol, {VoidCallback? onPressed, double size = 40}) {
  return SizedBox.square(
    dimension: size,
    child: CNButton.icon(
      icon: CNSymbol(symbol, size: size * 0.3),
      onPressed: onPressed ?? () {},
      config: CNButtonConfig(
        style: CNButtonStyle.glass,
        width: size,
        minHeight: size,
      ),
    ),
  );
}

Widget _switch(String label, ValueNotifier<bool> value) {
  return ValueListenableBuilder<bool>(
    valueListenable: value,
    builder: (context, v, _) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: SwitchListTile(
          title: Text(label),
          value: v,
          onChanged: (n) => value.value = n,
        ),
      ),
    ),
  );
}

Widget _back(BuildContext context) =>
    _icon('chevron.left', onPressed: () => Navigator.of(context).maybePop());

Widget _row(String text, {VoidCallback? onTap}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: Text(text)),
      ),
    ),
  );
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Home',
      leading: _icon(
        'xmark',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      actions: [_icon('bell')],
      children: [
        _switch('AppBar clipBehavior: Clip.none', _clipNone),
        _switch('Solid app bar colour', _solidBar),
        _switch('Chip row (list pages)', _chips),
        for (final name in ['Lanterns', 'Pebbles', 'Kites'])
          _row(name, onTap: () => _push(context, (_) => _ListPage(name: name))),
        for (var i = 1; i <= 8; i++)
          _row(
            'Recent item $i',
            onTap: () => _push(context, (_) => _DetailPage(number: i)),
          ),
      ],
    );
  }
}

class _CalendarTab extends StatelessWidget {
  const _CalendarTab();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Calendar',
      actions: [_icon('calendar')],
      fab: _icon(
        'plus',
        size: 56,
        onPressed: () => _push(context, (_) => const _FormPage()),
      ),
      children: [
        for (var i = 1; i <= 12; i++)
          _row(
            'Event $i',
            onTap: () => _push(context, (_) => _DetailPage(number: i)),
          ),
      ],
    );
  }
}

class _ListPage extends StatelessWidget {
  const _ListPage({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: name,
      leading: _back(context),
      actions: [_icon('arrow.clockwise'), _icon('slider.horizontal.3')],
      fab: _icon(
        'plus',
        size: 56,
        onPressed: () => _push(context, (_) => const _FormPage()),
      ),
      children: [
        if (_chips.value) const _ChipRow(),
        for (var i = 1; i <= 16; i++)
          _row(
            '$name ${100 + i}',
            onTap: () => _push(context, (_) => _DetailPage(number: i)),
          ),
      ],
    );
  }
}

class _DetailPage extends StatelessWidget {
  const _DetailPage({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Item #$number',
      leading: _back(context),
      actions: [_icon('pencil'), _icon('person.2')],
      bottom: CNButton(
        label: 'View all',
        icon: const CNSymbol('arrow.right', size: 14),
        onPressed: () => _push(context, (_) => const _ListPage(name: 'All')),
        config: const CNButtonConfig(
          style: CNButtonStyle.glass,
          minHeight: 48,
          borderRadius: 12,
          imagePlacement: CNImagePlacement.trailing,
          imagePadding: 6,
        ),
      ),
      children: [
        for (var i = 1; i <= 10; i++) _row('Line $i of item #$number'),
      ],
    );
  }
}

class _FormPage extends StatelessWidget {
  const _FormPage();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'New item',
      leading: _back(context),
      actions: [_icon('checkmark')],
      children: [
        for (final field in ['Name', 'Colour', 'Notes'])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              decoration: InputDecoration(
                labelText: field,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A horizontally scrolling row of native chips. It keeps its clip: without
/// it, the chips would slide over the widgets beside the row.
class _ChipRow extends StatelessWidget {
  const _ChipRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final label in [
              'All',
              'Lit',
              'Paper',
              'Glass',
              'Outdoor',
              'Hanging',
              'Gifts',
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: CNButton(
                  label: label,
                  onPressed: () {},
                  config: const CNButtonConfig(
                    style: CNButtonStyle.glass,
                    shrinkWrap: true,
                    minHeight: 34,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
