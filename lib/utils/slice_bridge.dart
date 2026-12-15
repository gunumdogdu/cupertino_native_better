import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Keeps the Flutter content a modal paints after a native view of its own
/// on screen (#192).
///
/// **The bug.** On iOS the engine draws Flutter content painted above a
/// platform view into an overlay layer: the content painted after each
/// platform view, where it touches that view or one painted before it, goes
/// into one overlay, sized to the bounding box of those places. That box is
/// then cut out of the base Flutter layer for the rest of the frame.
///
/// A modal's barrier covers the whole screen. When two native views stay
/// live under it (a `CNTabBar` and a `CNSwitch` with
/// `autoHideOnModal: false`, say), the barrier touches both, so its overlay
/// spans from the top one to the bottom one. Content the modal paints after
/// a native view of its own (a `CNSearchBar`, a glass `CNButton`) goes to
/// the base layer when it touches no native view, and inside that span it
/// is cut out: a Save button under a search bar in a sheet, or text under a
/// glass button in a dialog, isn't painted (it still takes taps).
///
/// **The fix.** Right after the native view, this draws a hairline well
/// outside the screen's edges. No pixel on screen changes, but the engine
/// sees a draw bigger than the screen, which touches every native view
/// below. So the content painted after the native view gets an overlay over
/// the same span, and all of it is painted there.
///
/// The draw is painted with the route's content, which is then moved
/// without being painted again (a sheet sliding up, a page sliding in), so
/// it keeps the place it had on screen when it was painted. It reaches two
/// screen lengths past each edge, so it still covers the screen, and its
/// edge stays off it, wherever the route moves within that (#205).
///
/// A clip around the native view (an `AppBar`, a scroll view, a dialog with
/// rounded corners) clips that draw too, so it no longer reaches the native
/// views under the route. So, right before the native view, this also
/// places an empty native view that covers the screen (#205). The engine
/// measures a native view without its clips, and everything painted after
/// it touches it, so all of it is painted in an overlay, clip or not. The
/// view is created the first time it is needed (the hairline covers the
/// frames until then) and kept until this widget goes. The hairline is
/// also drawn from the route's overlay, above the whole route and outside
/// every clip.
///
/// It draws only on iOS, in a modal route that shows the page under it: one
/// that isn't [ModalRoute.opaque], or an opaque one while it slides in or
/// out (#205). And only while at least two native views of this package are
/// live in other routes: with one, there is no span to fall into.
///
/// It doesn't draw while only a route over its own slides in or off: what
/// its route paints goes above the native views of the routes under it,
/// and those aren't painted under an opaque route. Drawn there, it only cut
/// the base layer out from under this route's own content and what the
/// route over it paints: in Flutter 3.47, both went missing around native
/// views in rounded clips (#254).
///
/// **The route over this one (#254).** What a route pushed over this one
/// paints before its own first native view goes with what this route
/// paints after its last native view. In Flutter 3.47, when that native
/// view is inside a rounded clip (a card with a photo), the engine draws
/// all of it above the native views only inside that clip, and the rest in
/// the base layer, under every native view: the pushed page's photo and
/// title show this page's native views through them, or nothing where
/// earlier overlays were cut out. So while a route over this one shows, one
/// view of this route places an empty native view that covers the screen
/// after the route's content (from its overlay, outside every clip).
/// Everything painted after it touches it, so all of it is painted in
/// overlays, above the native views of this route and those under it, in
/// every Flutter version. What this route paints is measured as before:
/// its own content isn't cut. (A view of a single point there left parts
/// of the route over this one unpainted, in every Flutter version; one that
/// covers the screen doesn't.)
class CNSliceBridge extends StatefulWidget {
  /// Wraps the native view [child].
  const CNSliceBridge({super.key, required this.child});

  /// The platform view.
  final Widget child;

  /// The live native views, by the route they are in, so each knows how
  /// many are live in other routes.
  static final Map<_CNSliceBridgeState, ModalRoute<dynamic>?> _live = {};
  static final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  static bool _changePending = false;

  /// The number of native views being tracked, for tests.
  @visibleForTesting
  static int get debugLiveCount => _live.length;

  /// Whether [ro] is the draw this paints in a route's overlay: it paints
  /// nothing on screen, so the modal measure leaves it out.
  static bool isOverlayBridge(RenderObject ro) => ro is _RenderOverlayBridge;

  static void _changed() {
    // Once per frame, after it: the bridges listening rebuild.
    if (_changePending) return;
    _changePending = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _changePending = false;
        _changes.value++;
      })
      ..ensureVisualUpdate();
  }

  @override
  State<CNSliceBridge> createState() => _CNSliceBridgeState();
}

class _CNSliceBridgeState extends State<CNSliceBridge> {
  ModalRoute<dynamic>? _route;

  /// The route's own animation: while it runs, an opaque route shows the
  /// page under it too (a push, a pop, a back swipe), so the bridge is
  /// needed there as well.
  Animation<double>? _animation;

  /// The animation of the route over this one, if it drives it: while it
  /// isn't dismissed, a route over this one shows (it slides in or off).
  Animation<double>? _secondaryAnimation;

  void _watchAnimations(ModalRoute<dynamic>? route) {
    _animation?.removeStatusListener(_onRouteAnimationStatus);
    _secondaryAnimation?.removeStatusListener(_onRouteAnimationStatus);
    _animation = route?.animation?..addStatusListener(_onRouteAnimationStatus);
    _secondaryAnimation = route?.secondaryAnimation
      ?..addStatusListener(_onRouteAnimationStatus);
  }

  void _onRouteAnimationStatus(AnimationStatus _) {
    if (mounted) setState(() {});
  }

  /// Only the route's own animation. While a route over this one slides in
  /// or off, the routes under this one aren't painted: bridging then only
  /// cut the base layer out from under what the route over it paints
  /// (#254).
  bool get _routeInTransition => _animation?.isAnimating ?? false;

  /// Whether a route over this one shows: one pushed over it (shown while it
  /// slides in, and for good if it doesn't cover the screen), or one sliding
  /// off it. A route being popped isn't current either, with nothing over
  /// it.
  bool get _covered {
    final route = _route;
    if (route == null) return false;
    if (route.isActive && !route.isCurrent) return true;
    final status = _secondaryAnimation?.status;
    return status != null && status != AnimationStatus.dismissed;
  }

  /// Whether this view places the empty native view after its route's
  /// content: one view per route does, the first one tracked.
  bool get _ownsRouteSentinel {
    final route = _route;
    if (route == null || _portal == null) return false;
    for (final entry in CNSliceBridge._live.entries) {
      if (entry.value == route && entry.key._portal != null) {
        return identical(entry.key, this);
      }
    }
    return false;
  }

  /// Set on the first build when the view is in a route with an overlay to
  /// draw in. It draws only while the view bridges, or places the empty
  /// native view after the route's content while a route over it shows.
  OverlayPortalController? _portal;
  bool _portalDecided = false;

  /// The empty native view placed before the view while it bridges,
  /// created the first time it does.
  UiKitViewController? _sentinel;
  bool _sentinelRequested = false;

  /// The empty native view placed after the route's content while a route
  /// over it shows, created the first time one does.
  UiKitViewController? _routeSentinel;
  bool _routeSentinelRequested = false;

  void _createSentinel() {
    _sentinelRequested = true;
    _createSentinelView((controller) => _sentinel = controller);
  }

  void _createRouteSentinel() {
    _routeSentinelRequested = true;
    _createSentinelView((controller) => _routeSentinel = controller);
  }

  void _createSentinelView(void Function(UiKitViewController) keep) {
    final id = platformViewsRegistry.getNextPlatformViewId();
    PlatformViewsService.initUiKitView(
          id: id,
          viewType: 'CNSliceSentinel',
          layoutDirection: TextDirection.ltr,
        )
        .then((controller) {
          if (!mounted) {
            controller.dispose();
            return;
          }
          setState(() => keep(controller));
        })
        .catchError((Object _) {
          // No native side (a test, an older build): the hairline alone.
        });
  }

  @override
  void initState() {
    super.initState();
    CNSliceBridge._changes.addListener(_onChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!CNSliceBridge._live.containsKey(this) || route != _route) {
      _route = route;
      _watchAnimations(route);
      CNSliceBridge._live[this] = route;
      CNSliceBridge._changed();
    }
    if (!_portalDecided) {
      // Decided once: adding or removing the portal later would create the
      // native view again.
      _portalDecided = true;
      // In an opaque route too: it shows the page under it while it slides
      // in or out (#205), and a route over it shows while it slides in or
      // off (#254). The portal draws only while the view bridges, or while
      // a route over this one shows.
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          route != null &&
          Overlay.maybeOf(context) != null) {
        _portal = OverlayPortalController()..show();
      }
    }
  }

  @override
  void dispose() {
    _sentinel?.dispose();
    _sentinel = null;
    _routeSentinel?.dispose();
    _routeSentinel = null;
    _watchAnimations(null);
    CNSliceBridge._changes.removeListener(_onChanged);
    CNSliceBridge._live.remove(this);
    CNSliceBridge._changed();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  bool get _bridges {
    if (defaultTargetPlatform != TargetPlatform.iOS) return false;
    final route = _route;
    if (route == null || (route.opaque && !_routeInTransition)) return false;
    var below = 0;
    for (final other in CNSliceBridge._live.values) {
      if (other != route && ++below >= 2) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final view = View.maybeOf(context);
    final screen = view == null
        ? Size.zero
        : view.physicalSize / view.devicePixelRatio;
    final bridges = _bridges && !screen.isEmpty;
    if (bridges && !_sentinelRequested) {
      _sentinelRequested = true;
      scheduleMicrotask(_createSentinel);
    }
    final Widget child = _SliceBridge(
      bridges: bridges,
      screen: screen,
      sentinelId: bridges ? _sentinel?.id : null,
      child: widget.child,
    );
    final portal = _portal;
    if (portal == null) return child;
    // The portal exists on iOS only.
    final covers = _covered && _ownsRouteSentinel;
    if (covers && !_routeSentinelRequested) {
      _routeSentinelRequested = true;
      scheduleMicrotask(_createRouteSentinel);
    }
    return OverlayPortal(
      controller: portal,
      overlayChildBuilder: (_) => _OverlayBridge(
        bridges: bridges,
        covers: covers && !screen.isEmpty,
        screen: screen,
        sentinelId: covers ? _routeSentinel?.id : null,
      ),
      child: child,
    );
  }
}

/// [screen] reaching two screen lengths past each edge, in [box]'s
/// coordinates: it still covers the screen, and its edge stays off it, after
/// the route moves [box] without painting it again. Null when [box] can't
/// be mapped to the screen.
Rect? _screenRectIn(RenderBox box, Size screen) {
  final toLocal = box.getTransformTo(null);
  if (toLocal.invert() == 0) return null;
  return MatrixUtils.transformRect(
    toLocal,
    (Offset.zero & screen).inflate(4 + 2 * screen.longestSide),
  );
}

/// Draws a hairline two screen lengths outside [screen]'s edges, in [box]'s
/// coordinates: nothing on screen, but a draw bigger than the screen for the
/// engine, even after the route moves [box] without painting it again.
void _drawScreenBridge(
  RenderBox box,
  PaintingContext context,
  Offset offset,
  Size screen,
) {
  final rect = _screenRectIn(box, screen);
  if (rect == null) return;
  context.canvas.drawRect(rect.shift(offset), _bridgePaint);
}

final Paint _bridgePaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1
  ..color = const Color(0x01000000);

class _SliceBridge extends SingleChildRenderObjectWidget {
  const _SliceBridge({
    required this.bridges,
    required this.screen,
    required this.sentinelId,
    required super.child,
  });

  final bool bridges;
  final Size screen;
  final int? sentinelId;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSliceBridge(
    bridges: bridges,
    screen: screen,
    sentinelId: sentinelId,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliceBridge renderObject,
  ) {
    renderObject
      ..bridges = bridges
      ..screen = screen
      ..sentinelId = sentinelId;
  }
}

class _RenderSliceBridge extends RenderProxyBox {
  _RenderSliceBridge({
    required bool bridges,
    required Size screen,
    required int? sentinelId,
  }) : _bridges = bridges,
       _screen = screen,
       _sentinelId = sentinelId;

  int? _sentinelId;
  set sentinelId(int? value) {
    if (value == _sentinelId) return;
    _sentinelId = value;
    markNeedsPaint();
  }

  bool _bridges;
  set bridges(bool value) {
    if (value == _bridges) return;
    _bridges = value;
    markNeedsPaint();
  }

  Size _screen;
  set screen(Size value) {
    if (value == _screen) return;
    _screen = value;
    if (_bridges) markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final sentinel = _sentinelId;
    if (_bridges && sentinel != null && child != null) {
      // Right before the native view, covering the screen whatever clips
      // it: everything painted after it touches it.
      final rect = _screenRectIn(this, _screen);
      if (rect != null) {
        context.addLayer(
          PlatformViewLayer(rect: rect.shift(offset), viewId: sentinel),
        );
      }
    }
    super.paint(context, offset);
    // After the native view: in the content painted after it.
    if (_bridges) _drawScreenBridge(this, context, offset, _screen);
  }
}

class _OverlayBridge extends LeafRenderObjectWidget {
  const _OverlayBridge({
    required this.bridges,
    required this.covers,
    required this.screen,
    required this.sentinelId,
  });

  final bool bridges;

  /// Whether a route over this one shows: the empty native view and the
  /// hairline go after the route's content.
  final bool covers;
  final Size screen;

  /// The empty native view placed after the route's content while a route
  /// over it shows.
  final int? sentinelId;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOverlayBridge(
    bridges: bridges,
    covers: covers,
    screen: screen,
    sentinelId: sentinelId,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderOverlayBridge renderObject,
  ) {
    renderObject
      ..bridges = bridges
      ..covers = covers
      ..screen = screen
      ..sentinelId = sentinelId;
  }
}

/// The draws in the route's overlay, painted after the route's content: no
/// size, no hits, no semantics.
class _RenderOverlayBridge extends RenderBox {
  _RenderOverlayBridge({
    required bool bridges,
    required bool covers,
    required Size screen,
    required int? sentinelId,
  }) : _bridges = bridges,
       _covers = covers,
       _screen = screen,
       _sentinelId = sentinelId;

  bool _bridges;
  set bridges(bool value) {
    if (value == _bridges) return;
    _bridges = value;
    markNeedsPaint();
  }

  bool _covers;
  set covers(bool value) {
    if (value == _covers) return;
    _covers = value;
    markNeedsPaint();
  }

  Size _screen;
  set screen(Size value) {
    if (value == _screen) return;
    _screen = value;
    if (_bridges || _covers) markNeedsPaint();
  }

  int? _sentinelId;
  set sentinelId(int? value) {
    if (value == _sentinelId) return;
    final had = _sentinelId != null;
    _sentinelId = value;
    if (had != (value != null)) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _sentinelId != null;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.smallest;

  @override
  bool hitTestSelf(Offset position) => false;

  @override
  void paint(PaintingContext context, Offset offset) {
    final id = _sentinelId;
    if (_covers && id != null) {
      // Covering the screen, wherever the routes move: everything painted
      // after it touches it, so all of it is painted in overlays, above
      // every native view of this route and the routes under it. What this
      // route painted before it is measured as without it.
      final rect = _screenRectIn(this, _screen);
      if (rect != null) {
        context.addLayer(
          PlatformViewLayer(rect: rect.shift(offset), viewId: id),
        );
      }
    }
    // The hairline too, for the frames before that view exists (the first
    // ones of the first push): what the route over this one paints then
    // touches every native view under it, so it is painted in one overlay
    // over all of them, as when this route bridged there.
    if (_bridges || _covers) _drawScreenBridge(this, context, offset, _screen);
  }
}
