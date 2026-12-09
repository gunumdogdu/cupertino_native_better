// Issue #229 / PR #230: Flutter content painted after a LiquidGlassContainer
// gets a lighter band with a hard edge where it crosses the view's bounds:
// the iOS glass draws its glow ~24 pt past its shape, and the engine draws
// later Flutter content above a platform view only inside the view's bounds.
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue229 \
//     --dart-define=SCENARIO=seam|touch|clip [--dart-define=AUTO=true]
//
// seam:  the reporter's repro. A snack bar in an OverlayEntry slides through
//        a floating glass bar (AUTO shows it every 7 s, in slow motion).
// touch: a native CNButton and a Flutter button 8 pt above a glass bar that
//        is painted after them. Taps are counted (ISSUE229 lines in the log).
// clip:  glass in places that clip it near its edge: a horizontal list with
//        8 pt padding, and a ClipRect the glass's own size.

import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class Issue229GlassGlowSeamTestPage extends StatelessWidget {
  const Issue229GlassGlowSeamTestPage({
    super.key,
    this.scenario = 'seam',
    this.auto = false,
    this.interactive = false,
  });

  final String scenario;
  final bool auto;

  /// The touch scenario's glass bar is interactive.
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    return switch (scenario) {
      'touch' => _TouchScenario(interactive: interactive),
      'clip' => _ClipScenario(auto: auto),
      _ => _SeamScenario(auto: auto),
    };
  }
}

// ---------------------------------------------------------------- seam

class _SeamScenario extends StatefulWidget {
  const _SeamScenario({required this.auto});

  final bool auto;

  @override
  State<_SeamScenario> createState() => _SeamScenarioState();
}

class _SeamScenarioState extends State<_SeamScenario> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.auto) {
      timeDilation = 4;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _timer = Timer.periodic(const Duration(seconds: 7), (_) {
          if (mounted) _showSnack(context);
        });
        Timer(const Duration(milliseconds: 1500), () {
          if (mounted) _showSnack(context);
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    timeDilation = 1;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('#229 glow seam')),
      body: Stack(
        children: [
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 160),
            itemCount: 20,
            itemBuilder: (_, i) => Container(
              height: 80,
              margin: const EdgeInsets.only(bottom: 12),
              color: i.isEven
                  ? const Color(0xFFE0E0E0)
                  : const Color(0xFFBDBDBD),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 20,
            child: LiquidGlassContainer(
              autoHideOnModal: false,
              config: LiquidGlassConfig(
                tint: Colors.white.withValues(alpha: 0.6),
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
                          child: OutlinedButton(
                            onPressed: () => _showSnack(context),
                            child: const Text('Show'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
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

void _showSnack(BuildContext context) {
  final controller = AnimationController(
    vsync: Navigator.of(context),
    duration: const Duration(milliseconds: 300),
  );
  final slide = Tween(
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
          child: Material(
            color: const Color(0xFF323232),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Lorem ipsum dolor sit amet',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Overlay.of(context).insert(entry);
  controller.forward().then((_) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    await controller.reverse();
    entry.remove();
    controller.dispose();
  });
}

// ---------------------------------------------------------------- touch

class _TouchScenario extends StatefulWidget {
  const _TouchScenario({required this.interactive});

  final bool interactive;

  @override
  State<_TouchScenario> createState() => _TouchScenarioState();
}

class _TouchScenarioState extends State<_TouchScenario> {
  final _nativeKey = GlobalKey();
  final _flutterKey = GlobalKey();
  final _glassKey = GlobalKey();
  final _inFlutterKey = GlobalKey();
  final _inNativeKey = GlobalKey();
  int _native = 0;
  int _flutter = 0;
  int _inFlutter = 0;
  int _inNative = 0;

  @override
  void initState() {
    super.initState();
    // Print the rects once laid out, so a tap runner can aim at them.
    Timer(const Duration(seconds: 2), () {
      for (final (name, key) in [
        ('native', _nativeKey),
        ('flutter', _flutterKey),
        ('glass', _glassKey),
        ('inFlutter', _inFlutterKey),
        ('inNative', _inNativeKey),
      ]) {
        final box = key.currentContext?.findRenderObject() as RenderBox?;
        if (box == null) continue;
        final r = box.localToGlobal(Offset.zero) & box.size;
        debugPrint(
          'ISSUE229 rect $name ${r.left.toStringAsFixed(1)} '
          '${r.top.toStringAsFixed(1)} ${r.right.toStringAsFixed(1)} '
          '${r.bottom.toStringAsFixed(1)}',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#229 taps beside the glass'),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: Text(
                'Native taps: $_native\nFlutter taps: $_flutter\n'
                'In glass: Flutter $_inFlutter, native $_inNative',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          // Painted before the glass bar, 8 pt above it.
          Positioned(
            left: 24,
            bottom: 20 + 64 + 8,
            child: SizedBox(
              key: _nativeKey,
              width: 150,
              height: 44,
              child: CNButton(
                label: 'Native',
                onPressed: () {
                  setState(() => _native++);
                  debugPrint('ISSUE229 tap native $_native');
                },
              ),
            ),
          ),
          Positioned(
            right: 24,
            bottom: 20 + 64 + 8,
            child: SizedBox(
              key: _flutterKey,
              width: 150,
              height: 44,
              child: CupertinoButton.filled(
                padding: EdgeInsets.zero,
                onPressed: () {
                  setState(() => _flutter++);
                  debugPrint('ISSUE229 tap flutter $_flutter');
                },
                child: const Text('Flutter'),
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 20,
            child: LiquidGlassContainer(
              key: _glassKey,
              config: LiquidGlassConfig(
                shape: CNGlassEffectShape.rect,
                cornerRadius: 20,
                interactive: widget.interactive,
              ),
              child: SizedBox(
                height: 64,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    CupertinoButton(
                      key: _inFlutterKey,
                      onPressed: () {
                        setState(() => _inFlutter++);
                        debugPrint('ISSUE229 tap inFlutter $_inFlutter');
                      },
                      child: const Text('In glass'),
                    ),
                    SizedBox(
                      key: _inNativeKey,
                      width: 130,
                      height: 44,
                      child: CNButton(
                        label: 'Native in glass',
                        onPressed: () {
                          setState(() => _inNative++);
                          debugPrint('ISSUE229 tap inNative $_inNative');
                        },
                      ),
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

// ---------------------------------------------------------------- clip

class _ClipScenario extends StatefulWidget {
  const _ClipScenario({required this.auto});

  /// Scrolls the chip list slowly back and forth, so screenshots catch the
  /// chips moving past the screen's edges.
  final bool auto;

  @override
  State<_ClipScenario> createState() => _ClipScenarioState();
}

class _ClipScenarioState extends State<_ClipScenario> {
  final _controller = ScrollController();
  bool _running = true;

  @override
  void initState() {
    super.initState();
    if (widget.auto) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _sweep());
    }
  }

  Future<void> _sweep() async {
    await Future<void>.delayed(const Duration(seconds: 1));
    while (_running && mounted && _controller.hasClients) {
      final max = _controller.position.maxScrollExtent;
      await _controller.animateTo(
        max,
        duration: const Duration(seconds: 8),
        curve: Curves.linear,
      );
      if (!_running || !mounted) return;
      await _controller.animateTo(
        0,
        duration: const Duration(seconds: 8),
        curve: Curves.linear,
      );
    }
  }

  @override
  void dispose() {
    _running = false;
    _controller.dispose();
    super.dispose();
  }

  static Widget _chip(String text) => LiquidGlassContainer(
    config: const LiquidGlassConfig(shape: CNGlassEffectShape.capsule),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFF202020),
      navigationBar: const CupertinoNavigationBar(
        middle: Text('#229 glass near a clip'),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 40),
            // A horizontal list with 8 pt padding: its viewport clips 8 pt
            // past the first chip.
            Container(
              color: const Color(0xFF303030),
              height: 64,
              child: ListView(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(8),
                children: [
                  for (final t in [
                    'Alpha',
                    'Beta',
                    'Gamma',
                    'Delta',
                    'Epsilon',
                    'Zeta',
                    'Eta',
                    'Theta',
                    'Iota',
                    'Kappa',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Center(child: _chip(t)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 60),
            // A ClipRect the glass's own size.
            Center(child: ClipRect(child: _chip('In a ClipRect'))),
            const SizedBox(height: 60),
            // Free, for comparison.
            Center(child: _chip('No clip')),
          ],
        ),
      ),
    );
  }
}
