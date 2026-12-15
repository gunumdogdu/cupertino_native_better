import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #256: the upper part of a pushed page goes dark while it slides in
/// (2.24.1, a follow-up of #254).
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/256
/// Reported by @des-aperitiv.
///
/// ### The claim
///
/// On Flutter 3.47, page A (dark) has glass `CNButton`s on cards that clip
/// to rounded corners. Page B is pushed with a `CupertinoPageRoute`: a
/// photo with glass buttons over it and a page counter, a title, info rows
/// and tabs, then the rest of the page. While B slides in (and as a pop
/// starts), B's photo, title, rows and tabs are dark; its native buttons,
/// the counter and the rest of the page show.
///
/// ### How this screen checks it
///
/// Tap a card. B's photo is orange, its title band blue, its tabs purple,
/// its banner brown and the rest of the page green. **Works:** every band
/// is painted in every frame of the push and the pop. **Broken:** some
/// bands are B's dark background while B slides.
///
/// `BCLIP` picks where B has a native view in a rounded clip:
/// - `card` (default): a rounded card with a glass button, between the
///   photo and the title.
/// - `buttons`: the glass buttons over the photo, each clipped to a circle,
///   with the page counter painted after them.
/// - `none`: no rounded clip on B.
///
/// AUTO (probe `issue256`) pushes B over 8 s and pops it over 8 s, printing
/// `CNB_SHOT 256-<step>` for a screenshot at each step. With `SLOW=false` it
/// pushes and pops twice at the normal speed instead, between `256-rec` and
/// `256-recstop`, for a screen recording.
class Issue256RoundedClipPushTestPage extends StatelessWidget {
  /// Creates the page.
  const Issue256RoundedClipPushTestPage({super.key, this.autoCycle = false});

  /// Pushes and pops by itself, printing `CNB_SHOT`.
  final bool autoCycle;

  @override
  Widget build(BuildContext context) => _PageA(autoCycle: autoCycle);
}

const _pageA = Color(0xFF1C1C1E);
const _cardA = Color(0xFF2C2C2E);
const _pageB = Color(0xFF101012);
const _photo = Color(0xFFFF8A00);
const _cardB = Color(0xFF2C3E70);
const _title = Color(0xFF0A84FF);
const _tabs = Color(0xFFBF5AF2);
const _banner = Color(0xFF7A4A1E);
const _rest = Color(0xFF1E8E3E);

/// The transition time while AUTO runs, so screenshots land mid-way.
Duration? _slow;

const _slowAuto = bool.fromEnvironment('SLOW', defaultValue: true);
const _bClip = String.fromEnvironment('BCLIP', defaultValue: 'card');

class _Route extends CupertinoPageRoute<void> {
  _Route({required super.builder});

  @override
  Duration get transitionDuration => _slow ?? super.transitionDuration;
}

class _PageA extends StatefulWidget {
  const _PageA({required this.autoCycle});

  final bool autoCycle;

  @override
  State<_PageA> createState() => _PageAState();
}

class _PageAState extends State<_PageA> {
  final _liked = <int>{};

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) unawaited(_run());
  }

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  void _shot(String tag) {
    if (mounted) debugPrint('CNB_SHOT 256-$tag');
  }

  void _open() =>
      Navigator.of(context).push(_Route(builder: (_) => const _PageB()));

  Future<void> _run() async {
    await _wait(3000);
    if (!mounted) return;
    _shot('rest');
    if (!_slowAuto) {
      _shot('rec');
      await _wait(2500);
      for (var i = 0; i < 2; i++) {
        if (!mounted) return;
        _open();
        await _wait(1500);
        if (!mounted) return;
        Navigator.of(context).pop();
        await _wait(1500);
      }
      _shot('recstop');
      await _wait(1500);
      _shot('popped');
      return;
    }
    _shot('rec');
    await _wait(1500);
    _slow = const Duration(seconds: 8);
    _open();
    for (final (ms, tag) in [
      (100, 'push0'),
      (300, 'push1'),
      (600, 'push2'),
      (1000, 'push3'),
      (2000, 'push4'),
      (2000, 'push5'),
    ]) {
      await _wait(ms);
      _shot(tag);
    }
    await _wait(4000);
    _shot('pushed');
    await _wait(1500);
    if (!mounted) return;
    Navigator.of(context).pop();
    for (final (ms, tag) in [(1500, 'pop1'), (2500, 'pop2')]) {
      await _wait(ms);
      _shot(tag);
    }
    await _wait(6000);
    _slow = null;
    _shot('recstop');
    await _wait(1000);
    _shot('popped');
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: _pageA,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Places',
                      style: TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  CNButton.icon(
                    icon: const CNSymbol('line.3.horizontal.decrease'),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                itemCount: 8,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GestureDetector(
                    onTap: _open,
                    // A card clips its photo to its rounded corners, and the
                    // heart with it.
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 120,
                        color: _cardA,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                'Place ${i + 1}',
                                style: const TextStyle(
                                  color: CupertinoColors.white,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            CNButton.icon(
                              icon: CNSymbol(
                                _liked.contains(i) ? 'heart.fill' : 'heart',
                              ),
                              onPressed: () => setState(
                                () => _liked.contains(i)
                                    ? _liked.remove(i)
                                    : _liked.add(i),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A glass button over B's photo, clipped to a circle with `BCLIP=buttons`.
class _PhotoButton extends StatelessWidget {
  const _PhotoButton({required this.symbol, required this.onPressed});

  final String symbol;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final button = CNButton.icon(
      icon: CNSymbol(symbol),
      onPressed: onPressed,
    );
    return _bClip == 'buttons' ? ClipOval(child: button) : button;
  }
}

class _Counter extends StatelessWidget {
  const _Counter();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        '1/50',
        style: TextStyle(color: Color(0xFF000000), fontSize: 15),
      ),
    );
  }
}

class _Band extends StatelessWidget {
  const _Band({required this.color, required this.height, this.child});

  final Color color;
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      child: child,
    );
  }
}

class _PageB extends StatelessWidget {
  const _PageB();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    const white = TextStyle(color: CupertinoColors.white, fontSize: 17);
    return CupertinoPageScaffold(
      backgroundColor: _pageB,
      child: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The photo, with the page counter on it.
                Container(
                  height: 280 + top,
                  color: _photo,
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.all(12),
                  child: _bClip == 'buttons' ? null : const _Counter(),
                ),
                if (_bClip == 'card')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    // A card that clips to its rounded corners, with a
                    // native button in it.
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 64,
                        color: _cardB,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text('Directions', style: white),
                            ),
                            CNButton.icon(
                              icon: const CNSymbol('location'),
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const _Band(
                  color: _title,
                  height: 120,
                  child: Text(
                    'Harbour lanterns\nOpen until 22:00 · 4.8',
                    style: TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const _Band(
                  color: _tabs,
                  height: 48,
                  child: Text('Overview   Photos   Reviews', style: white),
                ),
                const _Band(
                  color: _banner,
                  height: 64,
                  child: Text('Offers are booked in the app', style: white),
                ),
                const _Band(
                  color: _rest,
                  height: 900,
                  child: Text('The rest of the page', style: white),
                ),
              ],
            ),
          ),
          Positioned(
            top: top + 8,
            left: 16,
            child: _PhotoButton(
              symbol: 'chevron.backward',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            top: top + 8,
            right: 16,
            child: Row(
              children: [
                _PhotoButton(symbol: 'square.and.arrow.up', onPressed: () {}),
                const SizedBox(width: 8),
                _PhotoButton(symbol: 'heart', onPressed: () {}),
              ],
            ),
          ),
          // With `BCLIP=buttons`, the counter is painted after the clipped
          // buttons, over the photo.
          if (_bClip == 'buttons')
            Positioned(top: top + 236, right: 12, child: const _Counter()),
        ],
      ),
    );
  }
}
