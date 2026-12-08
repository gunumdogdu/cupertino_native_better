import 'package:flutter/foundation.dart';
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

    // Convert config to creation params
    final creationParams = <String, dynamic>{
      if (outset > 0) 'inset': outset,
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
      Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          // Glass effect background from native view - sized to match child
          // Wrap in IgnorePointer so the platform view never intercepts touches
          Positioned(
            left: -outset,
            top: -outset,
            right: -outset,
            bottom: -outset,
            child: IgnorePointer(child: platformView),
          ),
          // Child content rendered on top - determines the size
          // This will size the Stack, and Positioned.fill will match it
          widget.child,
        ],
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
  }

  Future<void> _updateConfig() async {
    final channel = _channel;
    if (channel == null) return;

    try {
      await channel.invokeMethod('updateConfig', {
        if (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)
          'inset': _outset,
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
