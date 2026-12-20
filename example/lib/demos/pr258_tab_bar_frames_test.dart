import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// PR #258: a colour image item keeps its colours while a monochrome image
/// and SF Symbols follow the tint; `CNTabBar.onItemFrames` says where each
/// item is. Red outlines are drawn where the frames put the items, so they
/// should sit on the icons, also after "Move bar" slides the bar up.
///
/// FRAMES=global draws the frames as screen rects (the PR as opened);
/// otherwise they are taken in the bar's coordinates.
class Pr258TabBarFramesTestPage extends StatefulWidget {
  const Pr258TabBarFramesTestPage({super.key});

  @override
  State<Pr258TabBarFramesTestPage> createState() =>
      _Pr258TabBarFramesTestPageState();
}

class _Pr258TabBarFramesTestPageState extends State<Pr258TabBarFramesTestPage> {
  static const _global = String.fromEnvironment('FRAMES') == 'global';

  final GlobalKey _barKey = GlobalKey();
  List<Rect>? _frames;
  int _calls = 0;
  int _index = 0;
  bool _raised = false;

  /// [_frames] on the screen, worked out now.
  List<Rect> _onScreen() {
    final frames = _frames;
    if (frames == null) return const [];
    if (_global) return frames;
    final box = _barKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return const [];
    return [for (final f in frames) box.localToGlobal(f.topLeft) & f.size];
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PR #258 tab bar images and frames',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'frames (${_global ? 'global' : 'bar'}), '
                    'calls $_calls:\n'
                    '${_frames?.map((r) => '${r.left.toStringAsFixed(1)},'
                            '${r.top.toStringAsFixed(1)} '
                            '${r.width.toStringAsFixed(0)}x'
                            '${r.height.toStringAsFixed(0)}').join('\n') ?? 'null'}',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  CupertinoButton.filled(
                    onPressed: () => setState(() => _raised = !_raised),
                    child: Text(_raised ? 'Lower bar' : 'Move bar'),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 300),
              padding: EdgeInsets.only(bottom: _raised ? 160 : 0),
              // Puts the outlines on the screen again where the bar is now.
              onEnd: () => setState(() {}),
              child: CNTabBar(
                key: _barKey,
                items: const [
                  CNTabBarItem(label: 'Home', icon: CNSymbol('house.fill')),
                  CNTabBarItem(
                    label: 'Avatar',
                    imageAsset: CNImageAsset(
                      'assets/showcase/avatar_a.png',
                      size: 26,
                    ),
                  ),
                  CNTabBarItem(
                    label: 'Clock',
                    imageAsset: CNImageAsset(
                      'assets/icons/clock.png',
                      size: 24,
                    ),
                  ),
                  CNTabBarItem(label: 'Settings', icon: CNSymbol('gearshape')),
                ],
                currentIndex: _index,
                tint: CupertinoColors.systemGreen,
                onTap: (i) => setState(() => _index = i),
                onItemFrames: (frames) => setState(() {
                  _frames = frames;
                  _calls++;
                }),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _Outlines(_onScreen())),
            ),
          ),
        ],
      ),
    );
  }
}

class _Outlines extends CustomPainter {
  _Outlines(this.rects);

  final List<Rect> rects;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFF0000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final r in rects) {
      canvas.drawRect(r, paint);
    }
  }

  @override
  bool shouldRepaint(_Outlines old) => true;
}
