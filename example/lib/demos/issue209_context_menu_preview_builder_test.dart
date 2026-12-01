import 'dart:math' as math;

import 'package:cupertino_native_better/components/context_menu.dart'
    show debugContextMenuDetailDelay;
import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #209: `CNContextMenu` can only lift a picture of its child; a
/// compact tile can't lift a full detail view, as Photos lifts the whole
/// photo from a square thumbnail.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/209
/// Requested by @MarnoDev.
///
/// ### How this screen proves it
///
/// Long-press each tile.
///
///  * **Activity** (`previewBuilder`, own size): the tile lifts, then turns
///    into a full-width card with a heat map and three numbers, with 16 pt
///    corners. It turns back into the tile when the menu closes.
///  * **Focus** (`previewBuilder`, `previewSize: 300 x 380`, 28 pt corners):
///    the same with a set size and rounder corners.
///  * **Late** (`previewBuilder`): the preview says "Loading" when the finger
///    goes down and "Loaded" 900 ms later, after the menu is up. The lifted
///    card changes too: the picture is drawn again when the widget repaints.
///  * **Plain** (no builder): the card itself lifts, as since #138.
///
/// A tap on any tile still reaches it (the tap counter goes up).
///
/// ### #213: slow device
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/213
/// Reported by @MarnoDev.
///
/// On a slower phone the builder's picture can reach the native side after
/// UIKit has asked for the preview. The preview then fell back to the
/// child, at random from one press to the next. **Slow device** holds the
/// picture back by 1.5 s, so it is late on every press:
///
///  * **Before (2.16.0):** Activity, Focus and Late lift only the tile, as
///    Plain does.
///  * **After:** the tile lifts, and turns into the card when its picture
///    comes in, on every press.
class Issue209ContextMenuPreviewBuilderTestPage extends StatefulWidget {
  const Issue209ContextMenuPreviewBuilderTestPage({super.key});

  @override
  State<Issue209ContextMenuPreviewBuilderTestPage> createState() =>
      _Issue209ContextMenuPreviewBuilderTestPageState();
}

class _Issue209ContextMenuPreviewBuilderTestPageState
    extends State<Issue209ContextMenuPreviewBuilderTestPage> {
  String _status = '—';
  int _taps = 0;
  bool _slow = debugContextMenuDetailDelay != null;

  @override
  void dispose() {
    debugContextMenuDetailDelay = null;
    super.dispose();
  }

  static const _items = <CNPopupMenuEntry>[
    CNPopupMenuItem(label: 'Open', icon: CNSymbol('arrow.up.right.square')),
    CNPopupMenuItem(label: 'Share', icon: CNSymbol('square.and.arrow.up')),
    CNPopupMenuDivider(),
    CNPopupMenuItem(
      label: 'Remove',
      icon: CNSymbol('trash'),
      isDestructive: true,
    ),
  ];

  Widget _tile(String title, String value, Color color) {
    return GestureDetector(
      onTap: () => setState(() => _taps++),
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: CupertinoColors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(
                color: CupertinoColors.white,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#209: Context menu preview builder'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: CNContextMenu(
                    items: _items,
                    showsPreview: true,
                    previewCornerRadius: 16,
                    previewBuilder: (_) => const _ActivityDetail(),
                    onSelected: (p) => setState(() => _status = 'activity $p'),
                    child: _tile(
                      'Activity',
                      '84%',
                      CupertinoColors.systemIndigo,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CNContextMenu(
                    items: _items,
                    showsPreview: true,
                    previewCornerRadius: 28,
                    previewSize: const Size(300, 380),
                    previewBuilder: (_) => const _FocusDetail(),
                    onSelected: (p) => setState(() => _status = 'focus $p'),
                    child: _tile('Focus', '3 h', CupertinoColors.systemTeal),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: CNContextMenu(
                    items: _items,
                    showsPreview: true,
                    previewCornerRadius: 16,
                    previewBuilder: (_) => const _LateDetail(),
                    onSelected: (p) => setState(() => _status = 'late $p'),
                    child: _tile('Late', '…', CupertinoColors.systemOrange),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CNContextMenu(
                    items: _items,
                    showsPreview: true,
                    previewCornerRadius: 16,
                    onSelected: (p) => setState(() => _status = 'plain $p'),
                    child: _tile('Plain', '12', CupertinoColors.systemPink),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text('Slow device (#213): picture 1.5 s late'),
                ),
                CupertinoSwitch(
                  value: _slow,
                  onChanged: (v) => setState(() {
                    _slow = v;
                    debugContextMenuDetailDelay = v
                        ? const Duration(milliseconds: 1500)
                        : null;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'chosen: $_status   taps: $_taps',
              style: const TextStyle(fontFamily: 'Menlo', fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

/// A full-width card: a 20-week heat map of made-up values and three
/// numbers under it.
class _ActivityDetail extends StatelessWidget {
  const _ActivityDetail();

  @override
  Widget build(BuildContext context) {
    final random = math.Random(209);
    return Container(
      color: const Color(0xFF1C1C3A),
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Activity, last 20 weeks',
            style: TextStyle(
              color: CupertinoColors.white,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          AspectRatio(
            aspectRatio: 20 / 7,
            child: GridView.count(
              crossAxisCount: 20,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < 140; i++)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemGreen.withValues(
                        alpha: 0.15 + 0.85 * random.nextDouble(),
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Stat('Best streak', '12 days'),
              _Stat('Active days', '118'),
              _Stat('Average', '84%'),
            ],
          ),
        ],
      ),
    );
  }
}

class _FocusDetail extends StatelessWidget {
  const _FocusDetail();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0B3B40),
      padding: const EdgeInsets.all(22),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Focus',
            style: TextStyle(
              color: CupertinoColors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '3 h 10 min today',
            style: TextStyle(color: CupertinoColors.white, fontSize: 17),
          ),
          Spacer(),
          _Stat('This week', '17 h'),
          SizedBox(height: 12),
          _Stat('Longest session', '1 h 25 min'),
        ],
      ),
    );
  }
}

/// "Loading", then "Loaded" 900 ms after it is built.
class _LateDetail extends StatefulWidget {
  const _LateDetail();

  @override
  State<_LateDetail> createState() => _LateDetailState();
}

class _LateDetailState extends State<_LateDetail> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _loaded = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      color: _loaded ? const Color(0xFF7A3E00) : const Color(0xFF3A3A3C),
      alignment: Alignment.center,
      child: Text(
        _loaded ? 'Loaded' : 'Loading',
        style: const TextStyle(
          color: CupertinoColors.white,
          fontSize: 34,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: CupertinoColors.systemGrey2,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: CupertinoColors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
