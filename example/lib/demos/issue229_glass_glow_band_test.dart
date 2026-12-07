import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';

/// Issue #229: Flutter content painted after a `LiquidGlassContainer` got a
/// lighter band with a hard edge where it crossed the glass view's edge.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/229
///
/// ### The claim
///
/// The glass draws its glow about 24 pt past its shape. The engine draws
/// Flutter content painted after a platform view above it only inside the
/// view's bounds; outside them the content stays under the view, and the
/// glow lies over it. A snack bar in an `OverlayEntry`, sliding out through
/// a floating glass bar, showed a white line along the view's edge.
///
/// ### How this screen proves it
///
/// A floating glass bar sits 20 pt above the bottom, over a striped list.
/// **Show** slides a dark snack bar up from under the bar and, after 2 s,
/// back down through it. **Slow motion** runs it at a quarter speed
/// (`timeDilation = 4`).
///
/// Before the fix, the part of the snack bar just past the bar's edge is
/// lighter than the rest, with a hard edge where the native view ends. With
/// the fix, the native view is larger than the bar by the glow's reach on
/// each side and the snack bar keeps one colour all the way. At rest the
/// bar looks the same.
///
/// With `autoCycle` the snack bar is shown by itself every 4 s, printing
/// `CNB_SHOT 229-<step>` while it crosses the bar's lower edge.
class Issue229GlassGlowBandTestPage extends StatefulWidget {
  const Issue229GlassGlowBandTestPage({super.key, this.autoCycle = false});

  final bool autoCycle;

  @override
  State<Issue229GlassGlowBandTestPage> createState() =>
      _Issue229GlassGlowBandTestPageState();
}

class _Issue229GlassGlowBandTestPageState
    extends State<Issue229GlassGlowBandTestPage>
    with TickerProviderStateMixin {
  static const Color _snackColor = Color(0xFF323232);

  bool _slow = false;
  bool _showing = false;
  int _step = 0;
  Timer? _auto;
  final List<AnimationController> _controllers = <AnimationController>[];
  final List<OverlayEntry> _entries = <OverlayEntry>[];

  @override
  void initState() {
    super.initState();
    if (widget.autoCycle) {
      _auto = Timer.periodic(const Duration(seconds: 4), (_) => _show());
    }
  }

  @override
  void dispose() {
    _auto?.cancel();
    timeDilation = 1;
    for (final entry in _entries) {
      entry.remove();
    }
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setSlow(bool value) {
    setState(() => _slow = value);
    timeDilation = value ? 4 : 1;
  }

  /// A snack bar in an `OverlayEntry` that slides up from the bottom,
  /// through the glass bar, and back down after 2 s.
  Future<void> _show() async {
    if (_showing || !mounted) return;
    setState(() => _showing = true);
    final step = ++_step;
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    final slide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOut));
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 20,
        right: 20,
        bottom: 0,
        child: SlideTransition(
          position: slide,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(context).bottom + 55,
            ),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _snackColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Lorem ipsum dolor sit amet',
                style: TextStyle(color: CupertinoColors.white, fontSize: 16),
              ),
            ),
          ),
        ),
      ),
    );
    _controllers.add(controller);
    _entries.add(entry);
    Overlay.of(context).insert(entry);

    await controller.forward();
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    // Mid-way down, the snack bar crosses the bar's lower edge.
    unawaited(
      Future<void>.delayed(
        const Duration(milliseconds: 150) * timeDilation,
        () => debugPrint('CNB_SHOT 229-$step'),
      ),
    );
    await controller.reverse();
    if (!mounted) return;
    entry.remove();
    controller.dispose();
    _entries.remove(entry);
    _controllers.remove(controller);
    setState(() => _showing = false);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('#229 Glow band'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Slow motion', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 6),
            CupertinoSwitch(value: _slow, onChanged: _setSlow),
          ],
        ),
      ),
      child: Stack(
        children: [
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 116, 16, 160),
            itemCount: 20,
            itemBuilder: (_, i) => Container(
              height: 80,
              margin: const EdgeInsets.only(bottom: 12),
              color: i.isEven
                  ? const Color(0xFFE0E0E0)
                  : const Color(0xFFBDBDBD),
            ),
          ),
          // A floating glass bar, 20 pt above the bottom.
          Positioned(
            left: 12,
            right: 12,
            bottom: 20,
            child: LiquidGlassContainer(
              autoHideOnModal: false,
              config: LiquidGlassConfig(
                tint: CupertinoColors.white.withValues(alpha: 0.6),
                shape: CNGlassEffectShape.rect,
                cornerRadius: 20,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F2F2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Lorem ipsum'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CupertinoButton.tinted(
                            onPressed: _showing ? null : _show,
                            child: const Text('Show'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CupertinoButton.filled(
                            onPressed: () {},
                            child: const Text('Two'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
