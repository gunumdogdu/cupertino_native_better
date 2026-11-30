import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../components/tab_bar.dart' show CNTabBarRouteObserver;
import 'modal_geometry.dart' show globalBoundsOf;

/// Position-aware destroy-on-modal helper for PlatformView-based CN-widgets.
///
/// **The bug.** Flutter's iOS hybrid composition inserts every `UiKitView`
/// from every Flutter route into a single shared PlatformView container
/// under the one `FlutterView`. Modal sheets are Flutter overlay layers
/// (not UIKit presentations), so when a CN-widget sits on the host page
/// AND another CN-widget lives inside a modal sheet, Flutter's per-frame
/// overlay-quad recomputation can desync with iOS's layer-tree mutations
/// during the sheet's drag, leaking host-page PlatformView pixels through
/// the sheet's scrim (Issue #53).
///
/// **The fix.** Remove host-page PlatformViews while a sheet is up. To
/// avoid pointlessly destroying widgets that are nowhere near the sheet
/// (e.g. an `AppBar` button while a 30%-tall sheet is open), this mixin
/// is **position-aware**: only a widget whose rect the sheet covers is
/// removed ([CNTabBarRouteObserver.modalRect]).
///
/// **Where the sheet is.** `CNTabBarRouteObserver` measures what the top
/// modal route paints (its sheet, popup or dialog, not its barrier) after
/// every frame, whichever API opened it (#149). Sheets opened with
/// `CNBottomSheet`, or wrapped in `CNSheetGeometryProbe`, publish their
/// rect themselves ([CNTabBarRouteObserver.topModalRect]), which takes
/// precedence. When neither is known, the mixin falls back to "destroy
/// everything", the safe behavior that still kills the bleed.
///
/// **Mount-depth gate.** Widgets that are themselves rendered INSIDE a
/// sheet (e.g. a `CNSwitch` in the sheet's body) must not self-destroy.
/// The mixin captures `anyModalDepth` at mount time as `_mountDepth` and
/// only considers hiding when the live depth has grown PAST that snapshot.
///
/// **Usage.** Override [autoHideOnModal] to expose the widget's flag.
/// At the top of `build()` (right before constructing the `UiKitView`):
///
/// ```dart
/// final hidden = maybeHiddenPlaceholder(height: h, width: w);
/// if (hidden != null) return hidden;
/// ```
mixin ModalHideMixin<T extends StatefulWidget> on State<T> {
  int _mountDepth = 0;
  bool _modalUp = false;
  bool _modalAbove = false;

  /// Override to expose the widget's `autoHideOnModal` flag.
  bool get autoHideOnModal;

  /// Override to expose the per-instance `MethodChannel` for the
  /// underlying PlatformView so the mixin can call `setInteractive` on it
  /// when a modal opens/closes. Return null if no channel exists yet —
  /// the mixin then skips the native call (no harm; the AbsorbPointer
  /// wrap still runs as a no-op).
  ///
  /// The platform-side `MethodChannel` must implement a `"setInteractive"`
  /// handler that sets `view.isUserInteractionEnabled = interactive`
  /// (`{interactive: bool}`). This is the ONLY way to reliably block taps
  /// to a native iOS UIView during a Flutter modal — Flutter's
  /// `AbsorbPointer` does not propagate to native PlatformView touch
  /// handling.
  MethodChannel? get platformViewChannel => null;

  /// True iff this widget should currently render its hide placeholder
  /// (because a modal/sheet is covering its rect AND [autoHideOnModal]
  /// is true).
  bool get isHiddenForModal => _modalUp && autoHideOnModal;

  /// True iff a modal is currently presented above this widget's host
  /// route. Independent of geometry — covers widgets that stay visible
  /// (above the sheet) but should NOT be interactive while a sheet is up.
  /// Flutter's modal scrim doesn't block touches to native iOS PlatformView
  /// widgets, so we have to suppress interaction ourselves.
  bool get isAnyModalAbove => _modalAbove;

  @override
  void initState() {
    super.initState();
    _mountDepth = CNTabBarRouteObserver.anyModalDepth.value;
    _modalAbove = CNTabBarRouteObserver.anyModalDepth.value > _mountDepth;
    _modalUp = _computeShouldHide();
    CNTabBarRouteObserver.anyModalDepth.addListener(_onModalStateChanged);
    CNTabBarRouteObserver.topModalRect.addListener(_onModalStateChanged);
    CNTabBarRouteObserver.routeModalRect.addListener(_onModalStateChanged);
  }

  @override
  void dispose() {
    CNTabBarRouteObserver.anyModalDepth.removeListener(_onModalStateChanged);
    CNTabBarRouteObserver.topModalRect.removeListener(_onModalStateChanged);
    CNTabBarRouteObserver.routeModalRect.removeListener(_onModalStateChanged);
    super.dispose();
  }

  /// True iff a modal newer than this widget's host route is up AND either
  /// the sheet's rect isn't known (safe fallback: hide) OR this widget's own
  /// rect intersects it.
  bool _computeShouldHide() {
    final depth = CNTabBarRouteObserver.anyModalDepth.value;
    if (depth <= _mountDepth) return false;
    final sheetRect = CNTabBarRouteObserver.modalRect;
    if (sheetRect == null) {
      // Sheet geometry unknown. Fall back to the safe "destroy everything"
      // behavior so the bleed bug stays fixed.
      return true;
    }
    final myRect = _globalRect();
    // Can't measure (early frame, detached): be safe, destroy.
    if (myRect == null) return true;
    return myRect.overlaps(sheetRect);
  }

  /// This widget's global bounds, or null before it is laid out.
  Rect? _globalRect() {
    final ro = context.findRenderObject();
    if (ro is! RenderBox) return null;
    return globalBoundsOf(ro);
  }

  void _onModalStateChanged() {
    if (!mounted) return;
    // Schedule on post-frame so [_computeShouldHide] sees the latest layout,
    // and make sure that frame comes: the last rect of an animation arrives
    // after its last frame.
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final newAbove = CNTabBarRouteObserver.anyModalDepth.value > _mountDepth;
      final newHide = _computeShouldHide();
      // Capture the transition BEFORE setState (which would otherwise make
      // the diff always equal to itself, suppressing _applyNativeInteractive).
      final aboveChanged = newAbove != _modalAbove;
      final hideChanged = newHide != _modalUp;
      if (aboveChanged || hideChanged) {
        setState(() {
          _modalAbove = newAbove;
          _modalUp = newHide;
        });
      }
      _syncNativeInteractive();
    });
  }

  bool? _sentInteractive;

  /// Stops the native view from taking touches while a modal is above its
  /// route (#124, #43).
  ///
  /// The modal's barrier keeps touches from Flutter widgets under it, but
  /// a native view still gets them where it lies under the barrier: a tap
  /// on the barrier over a glass button sets off its press glow, and can
  /// run its action. Turning the native view's user interaction off leaves
  /// the widget tree as it is, so the view isn't created again, and its
  /// touches go to Flutter, which gives them to the barrier.
  ///
  /// iOS only: there the platform view is in the window's view hierarchy
  /// above Flutter's.
  void _syncNativeInteractive() {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    // A view removed under the modal has no native view to tell; the one
    // created after it is told by [resetModalInteraction].
    if (isHiddenForModal) return;
    final channel = platformViewChannel;
    if (channel == null) return;
    final interactive = !_modalAbove;
    if (interactive == _sentInteractive) return;
    _sentInteractive = interactive;
    // `catchError`: a view being created again answers asynchronously with
    // a MissingPluginException.
    channel
        .invokeMethod<void>('setInteractive', <String, Object?>{
          'interactive': interactive,
        })
        .catchError((Object _) {});
  }

  /// Sends the interaction state to a newly created native view, which
  /// starts out taking touches. Call from `onPlatformViewCreated`, once
  /// [platformViewChannel] returns the new view's channel.
  /// [HaloContainmentMixin.resetHaloContainment] calls it too.
  void resetModalInteraction() {
    _sentInteractive = true;
    _syncNativeInteractive();
  }

  /// Returns a same-sized [SizedBox] placeholder when [isHiddenForModal] is
  /// true, else null. Use as an early return at the top of `build()` so the
  /// live `UiKitView`/`AppKitView` is never constructed while a modal is
  /// up — that's what removes the PlatformView from the iOS shared
  /// container and fixes the bleed.
  Widget? maybeHiddenPlaceholder({double? height, double? width}) {
    if (!isHiddenForModal) return null;
    return SizedBox(height: height, width: width);
  }

  /// Returns [liveChild] unchanged; each widget calls it from build.
  ///
  /// It used to wrap the platform view in a [Stack] with an [AbsorbPointer],
  /// later a [Listener], on top while a modal was above. That changed the
  /// widget tree's shape, which created the platform view again on modal
  /// open and close. The native view's user interaction is turned off
  /// instead (`setInteractive`), which changes nothing in the tree (#124).
  Widget wrapWithModalInteractionGuard(Widget liveChild) => liveChild;
}

/// Drives the native halo containment (`setTransitioning`) of an iOS 26
/// Liquid Glass platform view (Issues #29, #124, #156 and #159).
///
/// At rest the glass view is unclipped, so it can draw its full soft glow.
/// Flutter draws what lies over the view inside its bounds above it, but
/// past its bounds the glow would draw over a sheet or page coming over it.
/// So while a sheet, popup, dialog or page is within reach of the glow,
/// the native view hides the part of its glow under it (`cuts`) and keeps
/// its full glass everywhere else:
///
///  * while the host route animates, because a page is pushed over it,
///    popped off it, or dragged by the back gesture (#29, #159); and
///  * while a modal route (a dialog, popup or sheet) is over a widget that
///    stays mounted, and its sheet, popup or dialog is within reach of the
///    widget's glow (#124, #156). This rule also holds when the host route
///    transitions with the modal, so the modal moves its secondary
///    animation: a sheet package's sheet route over a page in a
///    `PageRouteBuilder`, or `showCupertinoSheet` (#161). What covers the
///    widget is the sheet, not the sheet route's whole box.
///
/// When the position of what covers it can't be told (no
/// `CNTabBarRouteObserver`, or a modal whose bounds aren't known yet), the
/// native view is clipped to its bounds and its shadow cleared instead
/// (`active`), which leaves the glass flat. So is it on macOS, where the
/// engine clips every platform view to its bounds anyway.
///
/// The modal's bounds are measured after every frame while it moves, and
/// lead its motion by a frame ([CNTabBarRouteObserver.modalRect]); so are a
/// moving page's ([CNTabBarRouteObserver.movingRouteRect]). A modal whose
/// sheet, popup or dialog stays elsewhere leaves the widget its full
/// glass, dimmed by the barrier like the rest of the page: at rest (#149),
/// while it fades in or out, and while it moves the page under it, as
/// sheet packages that scale the page down do, also for as long as a finger
/// holds their sheet mid-drag (#156). A widget that [ModalHideMixin]
/// removed while the modal is up needs nothing.
///
/// A dialog fades in and out, so the glow under it fades as the dialog
/// does (`cutOpacity`), frame by frame, rather than being cut in the
/// dialog's shape while the dialog is still clear: a press glow from the
/// tap that opened it would end in a hard edge there (#124).
///
/// The glass view must not sit in a Flutter clip the size of the view (a
/// `ClipRect` around it): under a scaled page the engine can't always tell
/// that such a clip covers the view, and masks the view to its bounds,
/// which cuts the glow into a box (#156).
///
/// The modal rules read [CNTabBarRouteObserver.anyModalDepth],
/// [CNTabBarRouteObserver.modalBoundsPending] and
/// [CNTabBarRouteObserver.modalRect], so like `autoHideOnModal` they need a
/// `CNTabBarRouteObserver` in the navigator's `navigatorObservers`. They are
/// listened to directly, not after a frame: a modal that appears without an
/// entrance animation is contained against before its first frame, until
/// its bounds are known.
///
/// **Usage.** Mix in after [ModalHideMixin] and call
/// [resetHaloContainment] from `onPlatformViewCreated`, once
/// [ModalHideMixin.platformViewChannel] returns the new view's channel. The
/// native view must handle `setTransitioning` (`{active: bool, cuts:
/// [[left, top, right, bottom], ...], cutOpacity: double}`, the cuts in its
/// own coordinates and outside its bounds, `cutOpacity` from 0 to 1 and 1
/// when left out).
mixin HaloContainmentMixin<T extends StatefulWidget> on ModalHideMixin<T> {
  ModalRoute<dynamic>? _hostRoute;
  Animation<double>? _routeAnimation;
  bool _pageAwaited = false;
  bool? _sentContainment;
  List<double> _sentCuts = const <double>[];
  List<List<double>> _sentCutRects = const <List<double>>[];
  double _sentCutOpacity = 1;

  /// The dialog animations [_cutOpacity] reads, listened to so the cuts
  /// follow each frame of their fade.
  final Set<Animation<double>> _fadeAnimations = <Animation<double>>{};
  bool _fadeFrameArmed = false;

  /// Sends the cut opacity after the frame that draws the dialog where it is
  /// now, not when its animation ticks: that frame reaches the screen later.
  void _onFadeTick() {
    if (_fadeFrameArmed) return;
    _fadeFrameArmed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fadeFrameArmed = false;
      syncHaloContainment();
    });
  }

  /// How far past its bounds the glass can draw its glow and shadow.
  static const double _haloReach = 24;

  /// How far past its bounds a cut reaches: well past the glow.
  static const double _cutReach = 160;

  /// Whether the native view hides only the covered part of its glow. On
  /// macOS the engine clips every platform view to its bounds.
  static bool get _cutsSupported => defaultTargetPlatform == TargetPlatform.iOS;

  /// Whether the native view was last told to clip to its bounds, its glass
  /// flat.
  bool get isHaloContained => _sentContainment ?? false;

  /// The containment now: clipped, or the global rect of what covers part of
  /// the glow (`moving` when that is a page moving over or off this one), or
  /// neither. Null to keep what was sent.
  ({bool contained, Rect? cover, bool moving})? _haloState() {
    const full = (contained: false, cover: null, moving: false);
    const contained = (contained: true, cover: null, moving: false);
    final status = _routeAnimation?.status;
    final host = _hostRoute;
    if ((status == AnimationStatus.forward ||
            status == AnimationStatus.reverse) &&
        // A sheet route the host transitions with moves its secondary
        // animation too, but the modal rules below measure its sheet; its
        // route's box is the whole screen (#161).
        !(host != null &&
            CNTabBarRouteObserver.secondaryAnimationFollowsModal(host))) {
      // The page moving over or off this one hides the glow it covers,
      // where it is now (#159). Only an observer of this navigator can tell
      // where that is.
      final navigator = _hostRoute?.navigator;
      final observed =
          navigator?.widget.observers.any((o) => o is CNTabBarRouteObserver) ??
          false;
      if (!_cutsSupported || !observed) return contained;
      final moving = CNTabBarRouteObserver.movingRoute;
      final page = CNTabBarRouteObserver.movingRouteRect.value;
      if (page == null ||
          moving == null ||
          identical(moving, _hostRoute) ||
          !identical(moving.navigator, navigator)) {
        // The route starts moving before the navigator tells its observers
        // about the push or pop, in the same call: wait for it, a frame at
        // most.
        if (_pageAwaited) return contained;
        _pageAwaited = true;
        _retryAfterFrame();
        return _sentContainment == null ? full : null;
      }
      _pageAwaited = false;
      if (page.isEmpty) return full;
      final mine = _globalRect();
      if (mine == null) return _retryAfterFrame();
      return mine.inflate(_haloReach).overlaps(page)
          ? (contained: false, cover: page, moving: true)
          : full;
    }
    _pageAwaited = false;
    final modalAbove = CNTabBarRouteObserver.anyModalDepth.value > _mountDepth;
    if (!modalAbove || isHiddenForModal) return full;
    // A modal entering from nothing paints next to nothing in its first
    // frame: keep the glass as it is until its bounds are measured, so a
    // modal elsewhere doesn't clip it for that frame (#156).
    if (CNTabBarRouteObserver.modalBoundsPending.value) {
      return _sentContainment == null ? full : null;
    }
    // Where the sheet, popup or dialog is decides, while it moves too: a
    // barrier fading in or out dims the glass evenly, and a page the modal
    // moves carries the glass with it (#156).
    final sheet = CNTabBarRouteObserver.modalRect;
    if (sheet == null) return contained;
    // It paints nothing yet, as in the first frame of a sheet route's push.
    if (sheet.isEmpty) return full;
    final mine = _globalRect();
    if (mine == null) return _retryAfterFrame();
    if (!mine.inflate(_haloReach).overlaps(sheet)) return full;
    return _cutsSupported
        ? (contained: false, cover: sheet, moving: false)
        : contained;
  }

  /// How much of the glow the cuts hide, from 0 to 1: all of it under a
  /// sheet or page, which comes in opaque. A dialog fades in and out, so
  /// under it the glow fades as the dialog does, rather than being cut in
  /// the dialog's shape while the dialog is still clear: a press glow from
  /// the tap that opened it would end in a hard edge there (#124).
  double _cutOpacity() {
    final modals = CNTabBarRouteObserver.modalRoutes;
    if (modals.length <= _mountDepth) return 1;
    final top = modals.last;
    if (top is! RawDialogRoute) return 1;
    final animation = top.animation;
    if (animation == null) return 1;
    final t = Curves.easeInOut.transform(animation.value.clamp(0.0, 1.0));
    return (t * 100).roundToDouble() / 100;
  }

  /// Listens to the animations of the dialogs above this widget, and to
  /// nothing else.
  void _watchFadeAnimations() {
    final wanted = <Animation<double>>{};
    if (_cutsSupported) {
      for (final route in CNTabBarRouteObserver.modalRoutes.skip(_mountDepth)) {
        final animation = route is RawDialogRoute ? route.animation : null;
        if (animation != null) wanted.add(animation);
      }
    }
    for (final animation in _fadeAnimations.difference(wanted)) {
      animation.removeListener(_onFadeTick);
    }
    for (final animation in wanted.difference(_fadeAnimations)) {
      animation.addListener(_onFadeTick);
    }
    _fadeAnimations
      ..clear()
      ..addAll(wanted);
  }

  bool _retryArmed = false;

  /// Keeps what was sent while this widget isn't laid out where it is now,
  /// and decides again after the frame (#159). Nothing sent yet: contained.
  ({bool contained, Rect? cover, bool moving})? _retryAfterFrame() {
    if (!_retryArmed) {
      _retryArmed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _retryArmed = false;
        syncHaloContainment();
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
    return _sentContainment == null
        ? (contained: true, cover: null, moving: false)
        : null;
  }

  /// The parts of [cover] (global) that lie past the glass view's bounds and
  /// within reach of its glow, as `[left, top, right, bottom]` rects in the
  /// view's own coordinates: at most four, not overlapping. Inside its
  /// bounds Flutter draws what covers the view above it.
  List<List<double>> _cutsFor(Rect cover) {
    final box = _glassBox();
    if (box == null || globalBoundsOf(box) == null) {
      return const <List<double>>[];
    }
    final toLocal = Matrix4.tryInvert(box.getTransformTo(null));
    if (toLocal == null) return const <List<double>>[];
    final bounds = Offset.zero & box.size;
    final local = MatrixUtils.transformRect(toLocal, cover);
    if (!bounds.inflate(_haloReach).overlaps(local)) {
      return const <List<double>>[];
    }
    final c = local.intersect(bounds.inflate(_cutReach));
    final pieces = <Rect>[];
    if (!c.overlaps(bounds)) {
      pieces.add(c);
    } else {
      final top = math.max(c.top, bounds.top);
      final bottom = math.min(c.bottom, bounds.bottom);
      pieces
        ..add(Rect.fromLTRB(c.left, c.top, c.right, top))
        ..add(Rect.fromLTRB(c.left, bottom, c.right, c.bottom))
        ..add(Rect.fromLTRB(c.left, top, bounds.left, bottom))
        ..add(Rect.fromLTRB(bounds.right, top, c.right, bottom));
    }
    double round(double v) => (v * 2).roundToDouble() / 2;
    return <List<double>>[
      for (final p in pieces)
        if (p.width > 0 && p.height > 0)
          <double>[
            round(p.left),
            round(p.top),
            round(p.right),
            round(p.bottom),
          ],
    ];
  }

  /// The render box of the glass platform view: the first `UiKitView` under
  /// this widget, else the widget's own box.
  RenderBox? _glassBox() {
    final root = context.findRenderObject();
    if (root is! RenderBox || !root.attached || !root.hasSize) return null;
    RenderBox? found;
    var budget = 64;
    void visit(RenderObject ro) {
      if (found != null || --budget < 0) return;
      if (ro is RenderUiKitView) {
        found = ro;
        return;
      }
      ro.visitChildren(visit);
    }

    visit(root);
    final box = found ?? root;
    return box.hasSize ? box : null;
  }

  @override
  void initState() {
    super.initState();
    CNTabBarRouteObserver.anyModalDepth.addListener(syncHaloContainment);
    CNTabBarRouteObserver.modalBoundsPending.addListener(syncHaloContainment);
    CNTabBarRouteObserver.topModalRect.addListener(syncHaloContainment);
    CNTabBarRouteObserver.routeModalRect.addListener(syncHaloContainment);
    CNTabBarRouteObserver.movingRouteRect.addListener(syncHaloContainment);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hostRoute = ModalRoute.of(context);
    final animation = _hostRoute?.secondaryAnimation;
    if (!identical(animation, _routeAnimation)) {
      _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
      _routeAnimation = animation;
      _routeAnimation?.addStatusListener(_onRouteAnimationStatus);
    }
    syncHaloContainment();
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    // `autoHideOnModal` may have changed.
    syncHaloContainment();
  }

  @override
  void dispose() {
    CNTabBarRouteObserver.anyModalDepth.removeListener(syncHaloContainment);
    CNTabBarRouteObserver.modalBoundsPending.removeListener(
      syncHaloContainment,
    );
    CNTabBarRouteObserver.topModalRect.removeListener(syncHaloContainment);
    CNTabBarRouteObserver.routeModalRect.removeListener(syncHaloContainment);
    CNTabBarRouteObserver.movingRouteRect.removeListener(syncHaloContainment);
    _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
    _routeAnimation = null;
    _hostRoute = null;
    for (final animation in _fadeAnimations) {
      animation.removeListener(_onFadeTick);
    }
    _fadeAnimations.clear();
    super.dispose();
  }

  void _onRouteAnimationStatus(AnimationStatus _) => syncHaloContainment();

  /// Sends the containment state to the native view if it changed since
  /// the last send.
  void syncHaloContainment() {
    if (!mounted) return;
    _watchFadeAnimations();
    final channel = platformViewChannel;
    if (channel == null) return;
    final state = _haloState();
    final bool contained;
    final List<List<double>> cuts;
    final double cutOpacity;
    if (state != null) {
      contained = state.contained;
      final cover = state.cover;
      cuts = cover == null ? const <List<double>>[] : _cutsFor(cover);
      // A page moving over or off this one comes in opaque.
      cutOpacity = cover == null || state.moving ? 1 : _cutOpacity();
    } else {
      // Keep the containment that was sent; the cuts still follow the
      // dialog's fade.
      final sent = _sentContainment;
      if (sent == null) return;
      contained = sent;
      cuts = _sentCutRects;
      cutOpacity = cuts.isEmpty ? 1 : _cutOpacity();
    }
    final flat = <double>[for (final c in cuts) ...c];
    if (contained == _sentContainment &&
        listEquals(flat, _sentCuts) &&
        cutOpacity == _sentCutOpacity) {
      return;
    }
    _sentContainment = contained;
    _sentCuts = flat;
    _sentCutRects = cuts;
    _sentCutOpacity = cutOpacity;
    // Fire-and-forget from a listener. `catchError`, not try/catch, because
    // the error (e.g. MissingPluginException while the view is recreated)
    // arrives asynchronously.
    channel
        .invokeMethod<void>('setTransitioning', <String, Object?>{
          'active': contained,
          if (cuts.isNotEmpty) 'cuts': cuts,
          if (cuts.isNotEmpty && cutOpacity < 1) 'cutOpacity': cutOpacity,
        })
        .catchError((Object _) {});
  }

  /// Sends the current state to a newly created native view, its
  /// interaction state too ([ModalHideMixin.resetModalInteraction]).
  void resetHaloContainment() {
    _sentContainment = null;
    _sentCuts = const <double>[];
    _sentCutRects = const <List<double>>[];
    _sentCutOpacity = 1;
    syncHaloContainment();
    resetModalInteraction();
  }
}
