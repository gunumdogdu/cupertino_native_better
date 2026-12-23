import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';

/// Issue #265 and PR #266: `CNScrollEdgeEffect.cornerRadius`, for a sheet
/// with rounded corners.
///
/// Issue: https://github.com/gunumdogdu/cupertino_native_better/issues/265
///
/// A sheet over a teal page, with an effect at its top and one at its bottom:
///
///  * **Clip:** the effects are inside the sheet's `ClipRRect`. Flutter puts
///    a mask over their native views.
///  * **Radius:** the effects are outside it and round themselves with
///    `cornerRadius`. It should look the same as *Clip*.
///  * **Square:** outside it with no radius: their corners cover the sheet's.
///
/// The corners are 24 pt, larger than a sheet's usual 12, to be easy to see.
class Issue265ScrollEdgeCornersTestPage extends StatefulWidget {
  const Issue265ScrollEdgeCornersTestPage({super.key});

  @override
  State<Issue265ScrollEdgeCornersTestPage> createState() =>
      _Issue265ScrollEdgeCornersTestPageState();
}

enum _Corners { clip, radius, square }

class _Issue265ScrollEdgeCornersTestPageState
    extends State<Issue265ScrollEdgeCornersTestPage> {
  static const _radius = 24.0;

  final ScrollController _scroll = ScrollController(initialScrollOffset: 130);
  _Corners _corners = _Corners.clip;
  CNScrollEdgeStyle _style = CNScrollEdgeStyle.soft;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _effect(CNScrollEdge edge) => Align(
    alignment: edge == CNScrollEdge.top
        ? Alignment.topCenter
        : Alignment.bottomCenter,
    child: CNScrollEdgeEffect(
      edge: edge,
      height: 58,
      style: _style,
      cornerRadius: _corners == _Corners.radius ? _radius : 0,
      controller: _scroll,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(_radius);
    final list = ListView.builder(
      controller: _scroll,
      padding: EdgeInsets.zero,
      itemExtent: 44,
      itemCount: 60,
      itemBuilder: (context, i) => ColoredBox(
        color: i.isEven
            ? CupertinoColors.systemOrange
            : CupertinoColors.systemIndigo,
        child: Center(
          child: Text(
            'Row $i',
            style: const TextStyle(color: CupertinoColors.white),
          ),
        ),
      ),
    );
    final effects = [_effect(CNScrollEdge.top), _effect(CNScrollEdge.bottom)];
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemTeal,
      child: SafeArea(
        child: Column(
          children: [
            CupertinoSlidingSegmentedControl<_Corners>(
              groupValue: _corners,
              children: const {
                _Corners.clip: Text('Clip'),
                _Corners.radius: Text('Radius'),
                _Corners.square: Text('Square'),
              },
              onValueChanged: (v) => setState(() => _corners = v!),
            ),
            const SizedBox(height: 8),
            CupertinoSlidingSegmentedControl<CNScrollEdgeStyle>(
              groupValue: _style,
              children: const {
                CNScrollEdgeStyle.soft: Text('Soft'),
                CNScrollEdgeStyle.hard: Text('Hard'),
              },
              onValueChanged: (v) => setState(() => _style = v!),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: CupertinoColors.white,
                  borderRadius: corners,
                ),
                child: _corners == _Corners.clip
                    ? ClipRRect(
                        borderRadius: corners,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [list, ...effects],
                        ),
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(borderRadius: corners, child: list),
                          ...effects,
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
