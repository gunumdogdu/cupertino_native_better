// Issue #239: since 2.20.1, in a right-to-left app, a band of the top page's
// background covered part of its content while a page was pushed over a page
// with a LiquidGlassContainer closer than 24 pt to its side edges: the glass's
// native view reached past the page's edge, over the page on top.
//
//   flutter run -t lib/pr_probe_entry.dart --dart-define=PROBE=issue239 \
//     [--dart-define=AUTO=true]
//
// Right to left. The home page holds two native buttons. "Open A" pushes a
// page with a floating glass bar 12 pt from its sides; "Open B" there pushes
// a page with a plain native view and red content under it. AUTO opens A,
// then pushes and pops B in slow motion (timeDilation 5), over and over.

import 'dart:async';

import 'package:cupertino_native_better/cupertino_native_better.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';

class Issue239GlassOutsetRtlPushTestPage extends StatefulWidget {
  const Issue239GlassOutsetRtlPushTestPage({super.key, this.auto = false});

  final bool auto;

  @override
  State<Issue239GlassOutsetRtlPushTestPage> createState() =>
      _Issue239GlassOutsetRtlPushTestPageState();
}

class _Issue239GlassOutsetRtlPushTestPageState
    extends State<Issue239GlassOutsetRtlPushTestPage> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.auto) {
      Timer(const Duration(milliseconds: 1500), () {
        _navigatorKey.currentState?.push(_pageA());
        Timer(const Duration(milliseconds: 1500), _cycle);
      });
    }
  }

  /// Pushes B in slow motion, waits, pops it in slow motion, and repeats.
  void _cycle() {
    final nav = _navigatorKey.currentState;
    if (!mounted || nav == null) return;
    timeDilation = 5;
    nav.push(_pageB());
    _timer = Timer(const Duration(seconds: 5), () {
      nav.pop();
      _timer = Timer(const Duration(seconds: 5), _cycle);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    timeDilation = 1;
    super.dispose();
  }

  static Route<void> _pageA() => CupertinoPageRoute<void>(
    builder: (context) => CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('A')),
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 120, 16, 160),
            children: [
              CupertinoButton.filled(
                onPressed: () => Navigator.of(context).push(_pageB()),
                child: const Text('Open B'),
              ),
              for (var i = 0; i < 8; i++)
                Container(
                  height: 60,
                  margin: const EdgeInsets.only(top: 12),
                  color: const Color(0xFFDDDDDD),
                ),
            ],
          ),
          // A floating glass bar 12 pt from the sides.
          Positioned(
            left: 12,
            right: 12,
            bottom: 24,
            child: LiquidGlassContainer(
              autoHideOnModal: false,
              config: const LiquidGlassConfig(
                shape: CNGlassEffectShape.rect,
                cornerRadius: 20,
              ),
              child: const SizedBox(
                height: 64,
                child: Center(child: Text('Glass bar')),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  static Route<void> _pageB() => CupertinoPageRoute<void>(
    builder: (context) => CupertinoPageScaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      navigationBar: const CupertinoNavigationBar(middle: Text('B')),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A plain native view, as a map would be (an empty one of the
            // package's, outside CNSliceBridge).
            const SizedBox(
              height: 220,
              child: UiKitView(viewType: 'CNSliceSentinel'),
            ),
            // Content painted after it.
            Container(
              height: 260,
              color: const Color(0xFFFF0000),
              alignment: Alignment.center,
              child: const Text(
                'Content under the native view',
                style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Navigator(
        key: _navigatorKey,
        onGenerateRoute: (_) => CupertinoPageRoute<void>(
          builder: (context) => CupertinoPageScaffold(
            navigationBar: const CupertinoNavigationBar(
              middle: Text('#239 RTL push over glass'),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Native views live under A, so the glass's CNSliceBridge
                  // places its sentinel while B slides in.
                  SizedBox(
                    width: 160,
                    height: 44,
                    child: CNButton(label: 'One', onPressed: () {}),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 160,
                    height: 44,
                    child: CNButton(label: 'Two', onPressed: () {}),
                  ),
                  const SizedBox(height: 24),
                  CupertinoButton.filled(
                    onPressed: () => Navigator.of(context).push(_pageA()),
                    child: const Text('Open A'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
