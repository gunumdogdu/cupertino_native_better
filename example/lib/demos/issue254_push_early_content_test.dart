import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

/// Issue #254: while an opaque page is pushed over a page with native views,
/// what the new page paints before its first native view is dark.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/254
/// Reported by @des-aperitiv.
///
/// ### The claim
///
/// Page A, dark, keeps several glass `CNButton`s live (a filter button in
/// its header, a heart on each card). Page B is pushed with a
/// `CupertinoPageRoute`: a photo and a title at the top, info rows and tabs,
/// then glass buttons over the photo, then the rest of the page. During the
/// push, B's part painted before its first native view (the photo, the
/// title, the rows, the tabs) is a dark block in A's colour. What B paints
/// after its native views, and the native buttons, show. Pop is clean.
///
/// ### How this screen checks it
///
/// Tap a card. B's photo is orange, its title and rows are on white, and
/// the rest of the page, painted after the glass buttons, is green.
/// **Works:** B is drawn in full in every frame of the push and the pop.
/// **Broken:** the orange photo and the rows are dark while B slides in.
///
/// AUTO (probe `issue254`) pushes B over 8 s and pops it over 8 s, printing
/// `CNB_SHOT 254-<step>` for a screenshot at each step. With `SLOW=false` it
/// pushes and pops twice at the normal speed instead, between `254-rec` and
/// `254-recstop`, for a screen recording.
///
/// The cards clip to their rounded corners, as cards with a photo do, and
/// the heart with them; `CLIP=false` draws them without a clip.
///
/// `FOREIGN=top` or `FOREIGN=bottom` adds a native view that isn't this
/// package's to A (the reporter's own text field): a search field in the
/// header, or a bar at the bottom painted after the list.
class Issue254PushEarlyContentTestPage extends StatelessWidget {
  /// Creates the page.
  const Issue254PushEarlyContentTestPage({super.key, this.autoCycle = false});

  /// Pushes and pops by itself, printing `CNB_SHOT`.
  final bool autoCycle;

  @override
  Widget build(BuildContext context) => _PageA(autoCycle: autoCycle);
}

const _pageA = Color(0xFF1C1C1E);
const _card = Color(0xFF2C2C2E);
const _photo = Color(0xFFFF8A00);
const _rest = Color(0xFF1E8E3E);

/// The transition time while AUTO runs, so screenshots land mid-way.
Duration? _slow;

const _slowAuto = bool.fromEnvironment('SLOW', defaultValue: true);
const _foreign = String.fromEnvironment('FOREIGN');
const _clipCards = bool.fromEnvironment('CLIP', defaultValue: true);

/// A native view that isn't one of this package's: an empty one, over a
/// Flutter field.
class _ForeignField extends StatelessWidget {
  const _ForeignField({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFF3A3A3C),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      child: Stack(
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 17),
          ),
          const Positioned.fill(
            child: UiKitView(
              viewType: 'CNSliceSentinel',
              creationParamsCodec: StandardMessageCodec(),
            ),
          ),
        ],
      ),
    );
  }
}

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
    if (mounted) debugPrint('CNB_SHOT 254-$tag');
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
            if (_foreign == 'top')
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _ForeignField(label: 'Search places'),
              ),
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
                      borderRadius: BorderRadius.circular(_clipCards ? 16 : 0),
                      clipBehavior: _clipCards ? Clip.antiAlias : Clip.none,
                      child: Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(16),
                        ),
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
            if (_foreign == 'bottom')
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 34),
                child: _ForeignField(label: 'Add a note'),
              ),
          ],
        ),
      ),
    );
  }
}

class _PageB extends StatelessWidget {
  const _PageB();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.white,
      child: Stack(
        children: [
          // Painted before B's first native view.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 300 + top, color: _photo),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  'Harbour lanterns',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
              ),
              for (final row in ['Open until 22:00', '4.8 · 120 reviews'])
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(row, style: const TextStyle(fontSize: 17)),
                ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Text('Overview', style: TextStyle(fontSize: 17)),
                    SizedBox(width: 24),
                    Text('Photos', style: TextStyle(fontSize: 17)),
                    SizedBox(width: 24),
                    Text('Reviews', style: TextStyle(fontSize: 17)),
                  ],
                ),
              ),
            ],
          ),
          // B's native views, over the photo.
          Positioned(
            top: top + 8,
            left: 16,
            child: CNButton.icon(
              icon: const CNSymbol('chevron.backward'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            top: top + 8,
            right: 16,
            child: Row(
              children: [
                CNButton.icon(
                  icon: const CNSymbol('square.and.arrow.up'),
                  onPressed: () {},
                ),
                const SizedBox(width: 8),
                CNButton.icon(icon: const CNSymbol('heart'), onPressed: () {}),
              ],
            ),
          ),
          // Painted after B's native views.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 260,
            child: Container(
              color: _rest,
              alignment: Alignment.center,
              child: const Text(
                'The rest of the page',
                style: TextStyle(color: CupertinoColors.white, fontSize: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
