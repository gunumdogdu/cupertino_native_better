import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../channel/params.dart';
import '../style/glass_effect.dart';
import '../utils/modal_hide_mixin.dart';
import '../utils/slice_bridge.dart';
import '../utils/theme_helper.dart';
import '../utils/platform_view_guard.dart';
import '../utils/version_detector.dart';

/// A container that applies Liquid Glass effects to its child widget.
///
/// On iOS 26+ this uses native SwiftUI rendering to apply the glass effect,
/// on macOS 26+ AppKit's `NSGlassEffectView`, and on macOS 12–15 an
/// `NSVisualEffectView`, the translucent material that preceded Liquid
/// Glass. On older iOS and other platforms, the child is returned unchanged.
///
/// The glass follows the app's brightness. [LiquidGlassConfig.appearance]
/// can keep it light or dark instead.
///
/// The glass takes the size of [child]: in a parent that stretches its
/// children, such as a [ListView], wrap it in an [Align] to keep it to the
/// child's own width.
///
/// The glass draws its glow and shadow past its shape, so its native view
/// reaches past [child] on each side: 24 points on iOS (unless the glass is
/// [LiquidGlassConfig.interactive]) and 12 on macOS. A clip around the
/// container that ends at the child's edges, such as a [ClipRect], clips
/// the glow and shadow too. To clip the child's content, put the clip
/// inside, around [child].
class LiquidGlassContainer extends StatefulWidget {
  /// Creates a Liquid Glass container.
  ///
  /// The [child] is the widget to apply the glass effect to.
  /// The [config] contains the glass effect configuration.
  const LiquidGlassContainer({
    super.key,
    required this.child,
    required this.config,
    this.autoHideOnModal = true,
  });

  /// The child widget to apply the glass effect to.
  final Widget child;

  /// The glass effect configuration.
  final LiquidGlassConfig config;

  /// When true (default), destroys the native container's PlatformView while
  /// a modal sheet is presented above this widget's host route. Prevents the
  /// iOS hybrid-composition z-order bleed (Issue #53) where host-page
  /// PlatformView pixels leak through a sheet that also contains a
  /// CN-widget. Requires `CNTabBarRouteObserver()` to be registered in the
  /// app's `navigatorObservers`. No effect on iOS < 26 / non-iOS (fallback
  /// path returns the child unchanged).
  ///
  /// When false, the native view stays while a modal (a dialog, popup or
  /// sheet) is up, and its Liquid Glass glow is clipped to the view's bounds
  /// from the modal's push until its exit animation ends, so no box shows
  /// around it through the modal's barrier (Issue #124).
  final bool autoHideOnModal;

  @override
  State<LiquidGlassContainer> createState() => _LiquidGlassContainerState();
}

class _LiquidGlassContainerState extends State<LiquidGlassContainer>
    with
        ModalHideMixin<LiquidGlassContainer>,
        HaloContainmentMixin<LiquidGlassContainer> {
  static const double _macShadowOutset = 12;

  /// How far past its shape the iOS glass draws its glow (the halo reach
  /// [HaloContainmentMixin] works with).
  static const double _iosGlowOutset = 24;

  /// How much larger than the child the platform view is on each side, with
  /// the glass inset by as much.
  ///
  /// Not for interactive glass on iOS: it takes the touches on its view, and
  /// a view past its shape would take them from the native views next to it
  /// that are painted before it. Other glass passes every touch through its
  /// view (#229).
  double get _outset => switch (defaultTargetPlatform) {
    TargetPlatform.macOS => _macShadowOutset,
    TargetPlatform.iOS => widget.config.interactive ? 0 : _iosGlowOutset,
    _ => 0,
  };

  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  MethodChannel? _channel;
  bool? _lastIsDark;

  /// The room between the glass and its page's left and right edges, in the
  /// page's own layout (route transitions don't count), or null before it
  /// is known or with no page around it.
  double? _roomLeft;
  double? _roomRight;

  /// Whether the probe has reported, even with no page to measure against.
  bool _roomKnown = false;

  /// The outset on the left and right on iOS: [_outset], but never past the
  /// page's edge (#239).
  ///
  /// During a route transition the previous page is still painted, shifted
  /// aside. A view past its edge lies over the page on top, and the engine
  /// sizes the layers it draws that page in from the views under them, so
  /// the part of the page above the view and the part painted after it no
  /// longer line up: a band of the page's background covers what is painted
  /// later. Past the page's edge the glow is off-screen at rest, so nothing
  /// is lost.
  double _sideOutset(double? room) {
    final outset = _outset;
    if (room == null || defaultTargetPlatform != TargetPlatform.iOS) {
      return outset;
    }
    return room.clamp(0.0, outset);
  }

  void _onPageRoom(double? left, double? right) {
    if (!mounted) return;
    if (!_roomKnown) {
      _roomKnown = true;
      _roomLeft = left;
      _roomRight = right;
      setState(() {});
      return;
    }
    if (left == null || right == null) return;
    if (_roomLeft != null &&
        (left - _roomLeft!).abs() < 0.5 &&
        (right - _roomRight!).abs() < 0.5) {
      return;
    }
    final before = (_sideOutset(_roomLeft), _sideOutset(_roomRight));
    _roomLeft = left;
    _roomRight = right;
    if ((_sideOutset(left), _sideOutset(right)) != before) {
      setState(() {});
      _updateConfig();
    }
  }

  // Halo containment (Issues #29 and #124) is driven by
  // HaloContainmentMixin.

  bool get _isDark => ThemeHelper.isDark(context);

  @override
  void initState() {
    super.initState();
    if (!PlatformViewGuard.isReady) {
      PlatformViewGuard.ensureScheduled();
      PlatformViewGuard.readyNotifier.addListener(_onPlatformViewGuardReady);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
  }

  @override
  void didUpdateWidget(LiquidGlassContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config) {
      _updateConfig();
    }
  }

  @override
  void dispose() {
    PlatformViewGuard.readyNotifier.removeListener(_onPlatformViewGuardReady);
    _channel?.setMethodCallHandler(null);
    _channel = null;
    super.dispose();
  }

  void _onPlatformViewGuardReady() {
    if (!mounted) return;
    PlatformViewGuard.readyNotifier.removeListener(_onPlatformViewGuardReady);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isIOSOrMacOS =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    // Liquid Glass on iOS 26+ and macOS 26+; before macOS 26 the macOS view
    // is the translucent material that preceded it.
    final shouldUseNative =
        isIOSOrMacOS && PlatformVersion.shouldUseNativeControls;

    if (!shouldUseNative) {
      return widget.child;
    }

    if (!PlatformViewGuard.isReady) {
      PlatformViewGuard.ensureScheduled();
      return widget.child;
    }

    return _buildNativeContainer(context);
  }

  Widget _buildNativeContainer(BuildContext context) {
    const viewType = 'CupertinoNativeLiquidGlassContainer';

    // Issue #53 fix: when a modal is presented above our host route, destroy
    // the native container's PlatformView so it's removed from the shared
    // iOS PlatformView container — otherwise its glass-effect background
    // bleeds through the sheet's scrim. Size unknown (this container is
    // sized by its child), so leave height/width null; the resulting
    // SizedBox collapses to zero and the child still renders on top via
    // the Stack below.
    final hidden = maybeHiddenPlaceholder();
    if (hidden != null) {
      return Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [hidden, widget.child],
      );
    }

    // The glass draws its glow and shadow past its shape, so the view is
    // larger than the child by this much on each side, and the glass inset
    // by as much.
    //
    // On macOS a platform view is clipped to its bounds, and this keeps the
    // shadow that outlines light glass on a light background visible.
    //
    // On iOS the glow draws past the view's bounds, and the engine draws
    // what Flutter paints after a platform view above it only inside the
    // view's bounds. Past them, the glow lay over that content, such as a
    // snack bar sliding through the glass, and lightened it up to a hard
    // line at the bounds. Covering the glow, the view keeps all of it under
    // what is painted later, as inside the glass. The native view then
    // passes the touches on it to the views under it (#229).
    final outset = _outset;
    final probing = defaultTargetPlatform == TargetPlatform.iOS && outset > 0;
    final left = _sideOutset(_roomLeft);
    final right = _sideOutset(_roomRight);

    // Convert config to creation params
    final creationParams = <String, dynamic>{
      if (outset > 0) 'inset': outset,
      if (left != outset) 'insetLeft': left,
      if (right != outset) 'insetRight': right,
      'effect': widget.config.effect.name,
      'shape': widget.config.shape.name,
      if (widget.config.cornerRadius != null)
        'cornerRadius': widget.config.cornerRadius,
      if (widget.config.tint != null)
        'tint': resolveColorToArgb(widget.config.tint!, context),
      'interactive': widget.config.interactive,
      'appearance': widget.config.appearance.name,
      'isDark': ThemeHelper.isDark(context),
    };

    final platformView = defaultTargetPlatform == TargetPlatform.iOS
        ? CNSliceBridge(
            child: UiKitView(
              viewType: viewType,
              creationParams: creationParams,
              creationParamsCodec: const StandardMessageCodec(),
              onPlatformViewCreated: _onCreated,
            ),
          )
        : AppKitView(
            viewType: viewType,
            creationParams: creationParams,
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: _onCreated,
          );

    // Use a Stack where the child determines the size
    // The platform view fills the child's bounds exactly
    // StackFit.passthrough sizes the Stack to match the non-positioned child
    // This allows parent widgets to control alignment via Center, Align, etc.
    return wrapWithModalInteractionGuard(
      _PageRoomProbe(
        enabled: probing,
        page: Overlay.maybeOf(context),
        onRoom: _onPageRoom,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.passthrough,
          children: [
            // Glass effect background from native view - sized to match child
            // Wrap in IgnorePointer so the platform view never intercepts touches
            // On iOS the view is created once the room to the page's edges
            // is known (the frame after the first), so it starts at its
            // final size rather than taking it a few frames later (#239).
            if (!probing || _roomKnown)
              Positioned(
                left: -left,
                top: -outset,
                right: -right,
                bottom: -outset,
                child: IgnorePointer(child: platformView),
              ),
            // Child content rendered on top - determines the size
            // This will size the Stack, and Positioned.fill will match it
            widget.child,
          ],
        ),
      ),
    );
  }

  void _onCreated(int id) {
    _channel = MethodChannel('CupertinoNativeLiquidGlassContainer_$id');
    _channel!.setMethodCallHandler((call) async {
      // Handle any method calls from native side if needed
      return null;
    });
    _lastIsDark = _isDark;
    resetHaloContainment();
    // The view is created with the outset known when it was built; the
    // room to the page's edges may have been measured since (#239).
    if (_roomLeft != null &&
        (_sideOutset(_roomLeft) != _outset ||
            _sideOutset(_roomRight) != _outset)) {
      _updateConfig();
    }
  }

  Future<void> _updateConfig() async {
    final channel = _channel;
    if (channel == null) return;

    try {
      await channel.invokeMethod('updateConfig', {
        if (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)
          'inset': _outset,
        if (defaultTargetPlatform == TargetPlatform.iOS) ...{
          'insetLeft': _sideOutset(_roomLeft),
          'insetRight': _sideOutset(_roomRight),
        },
        'effect': widget.config.effect.name,
        'shape': widget.config.shape.name,
        if (widget.config.cornerRadius != null)
          'cornerRadius': widget.config.cornerRadius,
        if (widget.config.tint != null)
          'tint': resolveColorToArgb(widget.config.tint!, context),
        'interactive': widget.config.interactive,
        'appearance': widget.config.appearance.name,
        'isDark': _isDark,
      });
    } catch (e) {
      // Ignore errors - view might not be ready yet
    }
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;

    final isDark = _isDark;
    if (_lastIsDark != isDark) {
      _lastIsDark = isDark;
      // Trigger a view refresh to pick up the new system appearance
      await _updateConfig();
    }
  }
}

/// Reports the room between its child and the left and right edges of the
/// page it is on (the [Overlay] of its navigator), measured in the page's
/// layout: the transforms that route transitions paint with are left out,
/// so a page sliding in or aside reports the same room as at rest (#239).
class _PageRoomProbe extends SingleChildRenderObjectWidget {
  const _PageRoomProbe({
    required this.enabled,
    required this.page,
    required this.onRoom,
    required super.child,
  });

  final bool enabled;
  final OverlayState? page;
  final void Function(double? left, double? right) onRoom;

  @override
  _RenderPageRoomProbe createRenderObject(BuildContext context) =>
      _RenderPageRoomProbe(enabled: enabled, page: page, onRoom: onRoom);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPageRoomProbe renderObject,
  ) {
    renderObject
      ..enabled = enabled
      ..page = page
      ..onRoom = onRoom;
  }
}

class _RenderPageRoomProbe extends RenderProxyBox {
  _RenderPageRoomProbe({
    required this.enabled,
    required this.page,
    required this.onRoom,
  });

  bool enabled;
  OverlayState? page;
  void Function(double? left, double? right) onRoom;
  bool _scheduled = false;

  @override
  void performLayout() {
    super.performLayout();
    _schedule();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    _schedule();
  }

  /// Measures after the frame, once every ancestor has placed its child.
  void _schedule() {
    if (!enabled || _scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (attached && enabled) _measure();
    });
  }

  void _measure() {
    final pageBox = page?.mounted == true
        ? page!.context.findRenderObject()
        : null;
    if (pageBox is! RenderBox || !pageBox.hasSize || !hasSize) {
      onRoom(null, null);
      return;
    }
    // A render object that can't map its child leaves the outset as it
    // was rather than break the frame.
    try {
      final transform = Matrix4.identity();
      RenderObject child = this;
      while (child != pageBox) {
        final parent = child.parent;
        if (parent == null) {
          onRoom(null, null); // Not on that page.
          return;
        }
        // Route transitions slide, fade and scale pages with these; leave
        // them out so the room is the page's own.
        if (parent is! RenderFractionalTranslation &&
            parent is! RenderTransform) {
          parent.applyPaintTransform(child, transform);
        }
        child = parent;
      }
      final left = MatrixUtils.transformPoint(transform, Offset.zero).dx;
      final right =
          pageBox.size.width -
          MatrixUtils.transformPoint(transform, Offset(size.width, 0)).dx;
      onRoom(left, right);
    } catch (_) {
      onRoom(null, null);
    }
  }
}
