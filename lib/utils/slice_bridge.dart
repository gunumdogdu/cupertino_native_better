import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' as ui show SceneBuilder;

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
///
/// **Rounded clips (#256).** In Flutter 3.47 (whose Dart is 3.13), what is
/// painted after a native view inside a rounded clip (a card, a circle) is
/// drawn above the native views only inside that clip; outside it, it is
/// drawn in the base layer. That empty native view, and the bridges of a
/// route that shows the routes under it, cut the whole base layer out, so
/// what a pushed page paints after a card with a native view in it (its
/// title, its tabs) wasn't painted while it slid in or off, or while it
/// showed over a page with native views (a sheet). So in those times, on
/// that engine, this also places an empty native view that covers the
/// screen right after each rounded clip around the native view, outside it:
/// what follows the clip is painted after a native view without a rounded
/// clip again, in an overlay above the native views. One is placed per
/// clip, by the first native view in it, as each frame is put together
/// (the clip may be painted again without the view). A few are kept ready
/// while native views are live, so they are there when a page first shows.
/// Flutter 3.50 went back to drawing all of it in overlays, so none is
/// placed there.
///
/// **Accessibility (#269).** What this draws in the route's overlay is in an
/// [OverlayPortal], whose overlay child has a semantics node even though it
/// describes nothing. Before Flutter 3.50.3, when the page around the native
/// view left the semantics tree without its route (a tab in an
/// [IndexedStack], a page under a scrim, one that fades in) and came back
/// while that node existed, the iOS engine lost the whole accessibility tree
/// until the app restarted (flutter/flutter#190357, flutter/flutter#194541).
/// So the portal shows only while it draws, and with semantics on, only
/// while the native view is where the semantics tree reaches it.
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

  /// Whether the engine draws what is painted after a native view inside a
  /// rounded clip above the native views only inside that clip (#256):
  /// Flutter 3.47, whose Dart is 3.13, in an app running on iOS. Flutter
  /// 3.50 reverted that change. Widget tests, which run on the computer,
  /// don't get the empty native views.
  static final bool _engineKeepsRoundedClips = _detectRoundedClipEngine();

  static bool _detectRoundedClipEngine() {
    try {
      if (!Platform.isIOS) return false;
      final match = RegExp(r'^(\d+)\.(\d+)\.').firstMatch(Platform.version);
      return match != null && match[1] == '3' && match[2] == '13';
    } catch (_) {
      return false;
    }
  }

  /// Overrides which engine [CNSliceBridge] assumes, for tests: true for
  /// one that keeps what follows a native view in a rounded clip inside the
  /// clip (Flutter 3.47), false for one that doesn't, null to detect it.
  @visibleForTesting
  static bool? debugRoundedClipEngineOverride;

  static bool get _roundedClipEngine =>
      debugRoundedClipEngineOverride ?? _engineKeepsRoundedClips;

  /// Empty native views kept ready, on that engine while native views are
  /// live, for the ones placed after rounded clips (#256). One created when
  /// a page first needs it comes a frame or two after the page first shows,
  /// and what the page paints after the clip isn't painted until then.
  static final List<UiKitViewController> _spareExits = [];
  static int _sparesPending = 0;
  static bool _sparesUnavailable = false;

  /// Whether a view is waiting for one.
  static bool _exitsWaiting = false;

  /// The fewest and the most kept ready.
  static const int _spareMin = 4;
  static const int _spareCap = 16;

  /// How many are kept ready: as many as the most rounded clips around the
  /// native views of one route, so a page like one already shown has them
  /// all when it first shows.
  static int get _spareTarget {
    final clips = <ModalRoute<dynamic>?, int>{};
    for (final entry in _live.entries) {
      clips[entry.value] = (clips[entry.value] ?? 0) + entry.key._clipsAround;
    }
    var most = _spareMin;
    for (final count in clips.values) {
      if (count > most) most = count;
    }
    return most > _spareCap ? _spareCap : most;
  }

  static void _fillSpares() {
    if (_sparesUnavailable || _live.isEmpty) return;
    final target = _spareTarget;
    while (_spareExits.length + _sparesPending < target) {
      _sparesPending++;
      PlatformViewsService.initUiKitView(
            id: platformViewsRegistry.getNextPlatformViewId(),
            viewType: 'CNSliceSentinel',
            layoutDirection: TextDirection.ltr,
          )
          .then((controller) {
            _sparesPending--;
            if (_live.isEmpty) {
              controller.dispose();
              return;
            }
            _spareExits.add(controller);
            if (_exitsWaiting) {
              _exitsWaiting = false;
              _changed();
            }
          })
          .catchError((Object _) {
            // No native side (a test, an older build).
            _sparesPending--;
            _sparesUnavailable = true;
          });
    }
  }

  /// Takes back the empty native views of a view that goes: kept ready
  /// while native views are live, disposed with the spares once none is.
  static void _giveBackExits(List<UiKitViewController> exits) {
    if (_live.isEmpty) {
      for (final exit in [...exits, ..._spareExits]) {
        exit.dispose();
      }
      _spareExits.clear();
      _sparesUnavailable = false;
      _exitsWaiting = false;
      return;
    }
    for (final exit in exits) {
      if (_spareExits.length < _spareCap) {
        _spareExits.add(exit);
      } else {
        exit.dispose();
      }
    }
  }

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
  /// content: one view per route does, the first one tracked whose portal
  /// can show.
  bool get _ownsRouteSentinel {
    final route = _route;
    if (route == null || _portal == null) return false;
    for (final entry in CNSliceBridge._live.entries) {
      if (entry.value == route &&
          entry.key._portal != null &&
          !entry.key._outOfSemantics) {
        return identical(entry.key, this);
      }
    }
    return false;
  }

  /// Set on the first build when the view is in a route with an overlay to
  /// draw in. It shows only while it draws (#269): while the view bridges,
  /// or places the empty native view after the route's content while a route
  /// over it shows.
  OverlayPortalController? _portal;
  bool _portalDecided = false;

  /// Whether the portal has something to draw, as of the last build.
  bool _portalDraws = false;

  /// Whether the semantics tree doesn't reach the view, as of the last frame
  /// it was checked in: the portal is then hidden (#269).
  bool _outOfSemantics = false;
  bool _portalWatched = false;

  /// Checks the portal after this frame, and after each one that follows
  /// while it draws or could: before a page that left the semantics tree in
  /// this frame can come back in the next.
  void _watchPortal() {
    if (_portalWatched) return;
    _portalWatched = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _portalWatched = false;
      final portal = _portal;
      if (!mounted || portal == null) return;
      final couldDraw = _portalDraws || (_outOfSemantics && _wouldDraw);
      final out =
          couldDraw &&
          SemanticsBinding.instance.semanticsEnabled &&
          !_semanticsReach();
      if (portal.isShowing && (out || !_portalDraws)) portal.hide();
      if (out != _outOfSemantics) {
        _outOfSemantics = out;
        // Another view of the route may have to take over, or give back.
        CNSliceBridge._changes.value++;
      }
      if (couldDraw) _watchPortal();
    });
  }

  /// Whether the portal would draw if the semantics tree reached the view.
  bool get _wouldDraw => _bridges || _covered;

  /// Whether the semantics tree reaches the view from the overlay its portal
  /// draws in: not in a hidden tab, not faded out, not scrolled away. True
  /// for a view whose whole route is offstage: the portal is too.
  ///
  /// An [ExcludeSemantics] around the view doesn't count: the view shows, so
  /// the draws are needed, and it doesn't come back into the tree.
  bool _semanticsReach() {
    final view = context.findRenderObject();
    final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
    if (view is! RenderBox || !view.hasSize || overlay == null) return false;
    var rect = Offset.zero & view.size;
    if (rect.isEmpty) return false;
    RenderObject child = view;
    while (child != overlay) {
      final parent = child.parent;
      if (parent == null) return false;
      if (parent is! RenderExcludeSemantics) {
        var visited = false;
        parent.visitChildrenForSemantics((object) {
          if (identical(object, child)) visited = true;
        });
        if (!visited) return parent == overlay;
      }
      final transform = Matrix4.identity();
      parent.applyPaintTransform(child, transform);
      rect = MatrixUtils.transformRect(transform, rect);
      final clip = parent.describeApproximatePaintClip(child);
      if (clip != null) rect = rect.intersect(clip);
      if (rect.isEmpty) return false;
      child = parent;
    }
    return true;
  }

  /// The empty native view placed before the view while it bridges,
  /// created the first time it does.
  UiKitViewController? _sentinel;
  bool _sentinelRequested = false;

  /// The empty native view placed after the route's content while a route
  /// over it shows, created the first time one does.
  UiKitViewController? _routeSentinel;
  bool _routeSentinelRequested = false;

  /// The empty native views placed right after the rounded clips around the
  /// view (#256), taken from the spares as the view needs them and given
  /// back when it goes.
  final List<UiKitViewController> _exits = [];
  int _exitsNeeded = 0;

  /// The rounded clips around the view, counted when it goes live on that
  /// engine.
  int _clipsAround = 0;

  void _needExits(int count) {
    if (!mounted || count <= _exitsNeeded) return;
    setState(() => _exitsNeeded = count);
  }

  void _takeExits() {
    if (_exits.length >= _exitsNeeded) return;
    final spares = CNSliceBridge._spareExits;
    while (_exits.length < _exitsNeeded && spares.isNotEmpty) {
      _exits.add(spares.removeLast());
    }
    if (_exits.length < _exitsNeeded) CNSliceBridge._exitsWaiting = true;
    scheduleMicrotask(CNSliceBridge._fillSpares);
  }

  /// The rounded clips the widgets above this view paint: the empty native
  /// views for them are then taken before it first shows. The view still
  /// counts the clips it is painted in, and asks for more.
  int _roundedClipsAbove() {
    var count = 0;
    context.visitAncestorElements((element) {
      if (element is RenderObjectElement &&
          _clipsRounded(element.renderObject)) {
        count++;
      }
      return true;
    });
    return count;
  }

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
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          CNSliceBridge._roundedClipEngine) {
        _clipsAround = _roundedClipsAbove();
        if (_clipsAround > _exitsNeeded) _exitsNeeded = _clipsAround;
        scheduleMicrotask(CNSliceBridge._fillSpares);
      }
    }
    if (!_portalDecided) {
      // Decided once: adding or removing the portal later would create the
      // native view again.
      _portalDecided = true;
      // In an opaque route too: it shows the page under it while it slides
      // in or out (#205), and a route over it shows while it slides in or
      // off (#254). The portal shows only while the view bridges, or while
      // a route over this one shows (#269).
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          route != null &&
          Overlay.maybeOf(context) != null) {
        _portal = OverlayPortalController();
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
    CNSliceBridge._giveBackExits(_exits);
    _exits.clear();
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

  /// Whether the view places an empty native view after each rounded clip
  /// around it (#256): on an engine that draws what follows the view outside
  /// such a clip in the base layer, while this route shows the routes under
  /// it and one of them has native views. The empty view after that route,
  /// or the bridges of this one, then cut the whole base layer out.
  bool get _closesClips {
    if (defaultTargetPlatform != TargetPlatform.iOS ||
        !CNSliceBridge._roundedClipEngine) {
      return false;
    }
    final route = _route;
    if (route == null || (route.opaque && !_routeInTransition)) return false;
    for (final other in CNSliceBridge._live.values) {
      if (other != route) return true;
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
    final closesClips = _closesClips && !screen.isEmpty;
    if (closesClips) _takeExits();
    final Widget child = _SliceBridge(
      bridges: bridges,
      screen: screen,
      sentinelId: bridges ? _sentinel?.id : null,
      exitIds: closesClips ? [for (final exit in _exits) exit.id] : null,
      onExitsNeeded: (count) => scheduleMicrotask(() => _needExits(count)),
      child: widget.child,
    );
    var portal = _portal;
    if (portal == null) return child;
    // The portal exists on iOS only.
    final covers = _covered && _ownsRouteSentinel;
    if (covers && !_routeSentinelRequested) {
      _routeSentinelRequested = true;
      scheduleMicrotask(_createRouteSentinel);
    }
    _portalDraws = (bridges || covers) && !_outOfSemantics;
    if (_portalDraws && !portal.isShowing) {
      // In this frame: a controller can't be shown during a build once it is
      // attached, but the portal takes over the state of a new one.
      portal = _portal = OverlayPortalController()..show();
    }
    if (_portalDraws || _outOfSemantics || portal.isShowing) _watchPortal();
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
    required this.exitIds,
    required this.onExitsNeeded,
    required super.child,
  });

  final bool bridges;
  final Size screen;
  final int? sentinelId;

  /// The empty native views to place after the rounded clips around the
  /// view (#256), or null when none are placed.
  final List<int>? exitIds;

  /// Called with the number of those needed when there are fewer.
  final ValueChanged<int> onExitsNeeded;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSliceBridge(
    bridges: bridges,
    screen: screen,
    sentinelId: sentinelId,
    exitIds: exitIds,
    onExitsNeeded: onExitsNeeded,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliceBridge renderObject,
  ) {
    renderObject
      ..bridges = bridges
      ..screen = screen
      ..sentinelId = sentinelId
      ..exitIds = exitIds
      ..onExitsNeeded = onExitsNeeded;
  }
}

/// An empty native view placed right after a rounded clip (#256).
class _ClipExitLayer extends PlatformViewLayer {
  _ClipExitLayer({required super.rect, required super.viewId});
}

/// Left right after a native view while it places empty native views after
/// the rounded clips around it (#256): it has them placed as each frame is
/// put together, which reaches it every frame.
class _ClipWatchLayer extends ContainerLayer {
  _ClipWatchLayer(this._box, this.rect);

  final _RenderSliceBridge _box;

  /// The screen, in this layer's coordinates.
  final Rect rect;

  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) => _box._closeClips(this);
}

/// Puts [layer] right after [anchor], in its parent. The layers after
/// [anchor] are held while they move, so none is disposed.
void _insertAfter(Layer anchor, Layer layer) {
  final parent = anchor.parent!;
  final after = <LayerHandle<Layer>>[
    for (
      Layer? next = anchor.nextSibling;
      next != null;
      next = next.nextSibling
    )
      LayerHandle<Layer>(next),
  ];
  for (final handle in after) {
    handle.layer!.remove();
  }
  parent.append(layer);
  for (final handle in after) {
    parent.append(handle.layer!);
    handle.layer = null;
  }
}

bool _isRoundedClip(Layer layer) =>
    layer is ClipRRectLayer ||
    layer is ClipRSuperellipseLayer ||
    layer is ClipPathLayer;

/// Whether [ro] paints a rounded clip around its child.
bool _clipsRounded(RenderObject ro) => switch (ro) {
  RenderClipRRect(:final clipBehavior) ||
  RenderClipRSuperellipse(:final clipBehavior) ||
  RenderClipOval(:final clipBehavior) ||
  RenderClipPath(:final clipBehavior) ||
  RenderPhysicalModel(:final clipBehavior) ||
  RenderPhysicalShape(:final clipBehavior) => clipBehavior != Clip.none,
  _ => false,
};

class _RenderSliceBridge extends RenderProxyBox {
  _RenderSliceBridge({
    required bool bridges,
    required Size screen,
    required int? sentinelId,
    required List<int>? exitIds,
    required this.onExitsNeeded,
  }) : _bridges = bridges,
       _screen = screen,
       _sentinelId = sentinelId,
       _exitIds = exitIds;

  ValueChanged<int> onExitsNeeded;

  List<int>? _exitIds;
  set exitIds(List<int>? value) {
    if (listEquals(value, _exitIds)) return;
    _exitIds = value;
    markNeedsPaint();
  }

  /// The empty native views this view placed after the clips around it.
  final List<_ClipExitLayer> _placed = [];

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
    _watchClips(context, offset);
  }

  /// The layer left after the native view while [exitIds] is set.
  _ClipWatchLayer? _watch;

  void _watchClips(PaintingContext context, Offset offset) {
    final rect = _exitIds == null || child == null
        ? null
        : _screenRectIn(this, _screen);
    if (rect == null) {
      _watch = null;
      _removeExits();
      return;
    }
    final watch = _watch = _ClipWatchLayer(this, rect.shift(offset));
    context.addLayer(watch);
  }

  /// Places an empty native view that covers the screen right after each
  /// rounded clip around [watch] that has none, outside the clip (#256):
  /// what follows the clip is then painted after a native view without a
  /// rounded clip. Called as each frame is put together, so a clip painted
  /// again without this view (behind a repaint boundary inside the clip)
  /// gets one too. One placed by another view in the clip is kept.
  void _closeClips(_ClipWatchLayer watch) {
    final ids = _exitIds;
    if (ids == null || watch != _watch || !attached) return;
    final kept = <_ClipExitLayer>{};
    final open = <({ContainerLayer clip, Rect rect})>[];
    // From the coordinates the view paints in to those of each layer's
    // parent.
    var toOuter = Matrix4.identity();
    Layer inner = watch;
    var layer = watch.parent;
    while (layer != null) {
      final step = Matrix4.identity();
      layer.applyTransform(inner, step);
      toOuter = step..multiply(toOuter);
      if (layer.parent != null && _isRoundedClip(layer)) {
        final next = layer.nextSibling;
        if (next is _ClipExitLayer) {
          kept.add(next);
        } else {
          open.add((
            clip: layer,
            rect: MatrixUtils.transformRect(toOuter, watch.rect),
          ));
        }
      }
      inner = layer;
      layer = layer.parent;
    }
    // Those this view placed that aren't after a clip around it any more
    // are taken out; one still in the frame isn't placed again in it.
    final busy = {for (final exit in kept) exit.viewId};
    for (final exit in _placed) {
      if (kept.contains(exit)) continue;
      if (exit.attached) busy.add(exit.viewId);
      exit.remove();
    }
    _placed
      ..clear()
      ..addAll(kept.where((exit) => ids.contains(exit.viewId)));
    final free = [
      for (final id in ids)
        if (!busy.contains(id)) id,
    ];
    for (var i = 0; i < open.length && i < free.length; i++) {
      final exit = _ClipExitLayer(rect: open[i].rect, viewId: free[i]);
      _insertAfter(open[i].clip, exit);
      _placed.add(exit);
    }
    if (open.length > free.length) {
      onExitsNeeded(ids.length + open.length - free.length);
    }
  }

  /// Removes the empty native views this view placed.
  void _removeExits() {
    for (final exit in _placed) {
      exit.remove();
    }
    _placed.clear();
  }

  @override
  void detach() {
    _watch = null;
    _removeExits();
    super.detach();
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
