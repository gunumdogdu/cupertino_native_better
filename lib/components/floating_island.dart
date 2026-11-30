import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../channel/params.dart';
import '../style/glass_effect.dart';
import '../utils/modal_hide_mixin.dart';
import '../utils/optional_method_call.dart';
import '../utils/slice_bridge.dart';
import '../utils/theme_helper.dart';
import '../utils/version_detector.dart';
import 'liquid_glass_container.dart';

/// Position for the floating island.
enum CNFloatingIslandPosition {
  /// Floating at the top of the screen.
  top,

  /// Floating at the bottom of the screen.
  bottom,
}

/// Controller for imperatively managing [CNFloatingIsland] state.
class CNFloatingIslandController {
  MethodChannel? _channel;
  VoidCallback? _onExpandChanged;
  bool _isExpanded = false;

  void _attach(MethodChannel channel) {
    _channel = channel;
  }

  void _detach() {
    _channel = null;
  }

  void _setExpandedState(bool expanded) {
    _isExpanded = expanded;
    _onExpandChanged?.call();
  }

  /// Whether the floating island is currently expanded.
  bool get isExpanded => _isExpanded;

  /// Expands the floating island to show expanded content.
  Future<void> expand({bool animated = true}) async {
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod('expand', {'animated': animated});
  }

  /// Collapses the floating island back to compact mode.
  Future<void> collapse({bool animated = true}) async {
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod('collapse', {'animated': animated});
  }

  /// Toggles between expanded and collapsed states.
  Future<void> toggle({bool animated = true}) async {
    if (_isExpanded) {
      await collapse(animated: animated);
    } else {
      await expand(animated: animated);
    }
  }

  /// Listen to expand/collapse state changes.
  set onExpandChanged(VoidCallback? callback) {
    _onExpandChanged = callback;
  }
}

/// A floating pill widget inspired by Apple's Dynamic Island.
///
/// The floating island can morph between a compact and expanded state with
/// smooth spring animations. It's perfect for notifications, music controls,
/// or any floating UI element.
///
/// On iOS 26+ the pill is a native Liquid Glass view. macOS has no
/// counterpart, so there, as on older iOS and other platforms, it is drawn
/// in Flutter.
///
/// Example:
/// ```dart
/// CNFloatingIsland(
///   collapsed: Row(
///     children: [
///       Icon(Icons.music_note),
///       SizedBox(width: 8),
///       Text('Now Playing'),
///     ],
///   ),
///   expanded: Column(
///     children: [
///       Image.asset('album_art.png'),
///       Text('Song Title'),
///       MusicControls(),
///     ],
///   ),
///   onTap: () => controller.toggle(),
/// )
/// ```
class CNFloatingIsland extends StatefulWidget {
  /// Creates a floating island.
  const CNFloatingIsland({
    super.key,
    required this.collapsed,
    this.expanded,
    this.isExpanded = false,
    this.onTap,
    this.onExpandStateChanged,
    this.position = CNFloatingIslandPosition.top,
    this.collapsedHeight = 44.0,
    this.collapsedWidth,
    this.expandedHeight,
    this.expandedWidth,
    this.cornerRadius,
    this.tint,
    this.animationDuration = const Duration(milliseconds: 400),
    this.springDamping = 0.8,
    this.springResponse = 0.4,
    this.margin = const EdgeInsets.all(16),
    this.controller,
    this.autoHideOnModal = true,
  });

  /// Content shown when collapsed (compact mode).
  final Widget collapsed;

  /// Content shown when expanded. If null, only collapsed content is shown.
  final Widget? expanded;

  /// Whether the island is currently expanded.
  ///
  /// Changing it opens or closes the island, as the controller's `expand`
  /// and `collapse` do.
  final bool isExpanded;

  /// Called when the island is tapped.
  final VoidCallback? onTap;

  /// Called when the expand state changes.
  ///
  /// A change of [isExpanded] by the parent is reported after the frame, so
  /// the callback may call `setState`.
  final ValueChanged<bool>? onExpandStateChanged;

  /// Position of the floating island.
  final CNFloatingIslandPosition position;

  /// Height when collapsed.
  final double collapsedHeight;

  /// Width when collapsed. If null, uses intrinsic width.
  final double? collapsedWidth;

  /// Height when expanded. If null, uses intrinsic height.
  final double? expandedHeight;

  /// Width when expanded. If null, fills available width minus margins.
  final double? expandedWidth;

  /// Corner radius. Defaults to half of collapsedHeight for pill shape.
  final double? cornerRadius;

  /// Tint color for the glass effect.
  final Color? tint;

  /// Duration of the expand/collapse animation.
  final Duration animationDuration;

  /// Spring damping for the animation (0.0 - 1.0).
  final double springDamping;

  /// Spring response time for the animation.
  final double springResponse;

  /// Margin around the floating island.
  final EdgeInsets margin;

  /// Controller for programmatic control.
  final CNFloatingIslandController? controller;

  /// When true (default), destroys the native floating island's PlatformView
  /// while a modal sheet is presented above this widget's host route. Fixes
  /// the iOS hybrid-composition z-order bleed (Issue #53) where a host-page
  /// CN-widget's pixels leak through a sheet that also contains a CN-widget.
  /// Requires `CNTabBarRouteObserver()` to be registered in the app's
  /// `navigatorObservers`. No effect on iOS < 26 / non-iOS (Flutter fallback).
  ///
  /// When false, the native view stays while a modal (a dialog, popup or
  /// sheet) is up, and its Liquid Glass glow is clipped to the view's bounds
  /// from the modal's push until its exit animation ends, so no box shows
  /// around it through the modal's barrier (Issue #124).
  final bool autoHideOnModal;

  @override
  State<CNFloatingIsland> createState() => _CNFloatingIslandState();
}

class _CNFloatingIslandState extends State<CNFloatingIsland>
    with
        SingleTickerProviderStateMixin,
        ModalHideMixin<CNFloatingIsland>,
        HaloContainmentMixin<CNFloatingIsland> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _controller._channel;

  late AnimationController _animationController;
  late Animation<double> _expandAnimation;

  CNFloatingIslandController? _internalController;
  bool _isExpanded = false;

  // Halo containment (Issues #29 and #124) is driven by
  // HaloContainmentMixin.

  bool? _lastIsDark;

  /// The options last sent to the native island, so a change of size,
  /// corner radius, tint or spring reaches it once (#128).
  Map<String, Object?>? _lastNativeConfig;

  CNFloatingIslandController get _controller =>
      widget.controller ??
      (_internalController ??= CNFloatingIslandController());

  double get _effectiveCornerRadius =>
      widget.cornerRadius ?? widget.collapsedHeight / 2;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.isExpanded;

    _animationController = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _setupAnimations();

    if (_isExpanded) {
      _animationController.value = 1.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final ch = _controller._channel;
    if (ch == null) return;
    final isDark = ThemeHelper.isDark(context);
    if (_lastIsDark != isDark) {
      try {
        await ch.invokeMethod('setBrightness', {'isDark': isDark});
        _lastIsDark = isDark;
      } catch (_) {
        // The native view is gone, e.g. hidden under a sheet; it is created
        // again with the current brightness.
      }
    }
  }

  void _setupAnimations() {
    _expandAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(CNFloatingIsland oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isExpanded != oldWidget.isExpanded &&
        widget.isExpanded != _isExpanded) {
      // The parent changed [CNFloatingIsland.isExpanded]: move the native
      // island too, and report the change after this build, where the
      // parent may call setState.
      _setExpanded(widget.isExpanded, notifyAfterBuild: true);
      final ch = _controller._channel;
      if (ch != null) {
        ch
            .invokeMethod(widget.isExpanded ? 'expand' : 'collapse', {
              'animated': true,
            })
            .catchError((_) {});
      }
    }

    if (widget.animationDuration != oldWidget.animationDuration) {
      _animationController.duration = widget.animationDuration;
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _controller._detach();
    super.dispose();
  }

  void _onPlatformViewCreated(int id) {
    final ch = MethodChannel('CNFloatingIsland_$id');
    _controller._attach(ch);
    ch.setMethodCallHandler(_onMethodCall);
    _lastIsDark = ThemeHelper.isDark(context);
    _lastNativeConfig = _nativeConfig(context);
    resetHaloContainment();
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'expanded':
        _setExpanded(true);
        break;
      case 'collapsed':
        _setExpanded(false);
        break;
      case 'tapped':
        widget.onTap?.call();
        break;
    }
    return null;
  }

  void _setExpanded(bool expanded, {bool notifyAfterBuild = false}) {
    if (_isExpanded != expanded) {
      setState(() => _isExpanded = expanded);
      if (notifyAfterBuild) {
        // Called from didUpdateWidget, inside the parent's build: listeners
        // that call setState would assert there.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _isExpanded != expanded) return;
          _controller._setExpandedState(expanded);
          widget.onExpandStateChanged?.call(expanded);
        });
      } else {
        _controller._setExpandedState(expanded);
        widget.onExpandStateChanged?.call(expanded);
      }

      if (expanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  void _onTap() {
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    // The native island is an iOS 26 view. macOS has no counterpart, so it
    // gets the Flutter island.
    final shouldUseNative =
        defaultTargetPlatform == TargetPlatform.iOS &&
        PlatformVersion.shouldUseNativeGlass;

    if (shouldUseNative) {
      return _buildNativeFloatingIsland(context);
    }

    return _buildFlutterFloatingIsland(context);
  }

  Widget _buildNativeFloatingIsland(BuildContext context) {
    // Mirror the live build's outer envelope (Padding(margin) + Align)
    // exactly so the surrounding layout doesn't shift when the native
    // view is hidden for a modal. The live build's Padding + Align
    // expand to fill the parent's incoming constraints, so the
    // placeholder uses the same wrapper with a same-sized inner
    // SizedBox at the pill's position.
    if (isHiddenForModal) {
      return _buildPositionedContainer(
        child: SizedBox(
          height: widget.collapsedHeight,
          width: widget.collapsedWidth,
        ),
      );
    }

    const viewType = 'CNFloatingIsland';
    final config = _nativeConfig(context);
    _syncNativeConfigIfNeeded(config);
    final creationParams = <String, dynamic>{
      'isExpanded': _isExpanded,
      ...config,
      'isDark': ThemeHelper.isDark(context),
    };

    final platformView = CNSliceBridge(
      child: UiKitView(
        viewType: viewType,
        creationParams: creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _onPlatformViewCreated,
      ),
    );

    return wrapWithModalInteractionGuard(
      _buildPositionedContainer(
        child: Stack(
          children: [
            Positioned.fill(child: IgnorePointer(child: platformView)),
            _buildContent(),
          ],
        ),
      ),
    );
  }

  /// The options of the native island that can change after it is created.
  Map<String, Object?> _nativeConfig(BuildContext context) => <String, Object?>{
    'position': widget.position.name,
    'collapsedHeight': widget.collapsedHeight,
    'collapsedWidth': widget.collapsedWidth,
    'expandedHeight': widget.expandedHeight,
    'expandedWidth': widget.expandedWidth,
    'cornerRadius': _effectiveCornerRadius,
    'tint': resolveColorToArgb(widget.tint, context),
    'springDamping': widget.springDamping,
    'springResponse': widget.springResponse,
  };

  void _syncNativeConfigIfNeeded(Map<String, Object?> config) {
    final ch = _controller._channel;
    if (ch == null || mapEquals(config, _lastNativeConfig)) return;
    _lastNativeConfig = config;
    ch.invokeOptionalMethod('setConfig', config).catchError((_) {});
  }

  Widget _buildFlutterFloatingIsland(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth - widget.margin.horizontal;
        final collapsedWidth = widget.collapsedWidth ?? 160;
        final expandedWidth = widget.expandedWidth ?? maxWidth;
        final expandedHeight = widget.expandedHeight ?? 200;

        return AnimatedBuilder(
          animation: _expandAnimation,
          builder: (context, child) {
            final currentWidth =
                collapsedWidth +
                (expandedWidth - collapsedWidth) * _expandAnimation.value;
            final currentHeight =
                widget.collapsedHeight +
                (expandedHeight - widget.collapsedHeight) *
                    _expandAnimation.value;
            final currentRadius =
                _effectiveCornerRadius +
                (24 - _effectiveCornerRadius) * _expandAnimation.value;

            return _buildPositionedContainer(
              child: GestureDetector(
                onTap: _onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 50),
                  width: currentWidth,
                  height: currentHeight,
                  child: LiquidGlassContainer(
                    config: LiquidGlassConfig(
                      effect: CNGlassEffect.regular,
                      shape: CNGlassEffectShape.rect,
                      cornerRadius: currentRadius,
                      tint: widget.tint,
                      interactive: true,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(currentRadius),
                      child: _buildContent(),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPositionedContainer({required Widget child}) {
    return Padding(
      padding: widget.margin,
      child: Align(
        alignment: widget.position == CNFloatingIslandPosition.top
            ? Alignment.topCenter
            : Alignment.bottomCenter,
        child: child,
      ),
    );
  }

  Widget _buildContent() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _isExpanded && widget.expanded != null
          ? KeyedSubtree(
              key: const ValueKey('expanded'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: widget.expanded!,
              ),
            )
          : KeyedSubtree(
              key: const ValueKey('collapsed'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: widget.collapsed,
              ),
            ),
    );
  }
}
