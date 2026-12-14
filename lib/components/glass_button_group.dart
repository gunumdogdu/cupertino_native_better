import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import '../channel/params.dart';
import '../style/button_data.dart';
import '../style/image_placement.dart';
import '../style/sf_symbol.dart';
import '../utils/cupertino_ui_bridge.dart';
import '../utils/icon_renderer.dart';
import '../utils/modal_hide_mixin.dart';
import '../utils/slice_bridge.dart';
import '../utils/theme_helper.dart';
import '../utils/version_detector.dart';
import 'button.dart';
import 'popup_menu_button.dart';

/// A group of buttons that can be rendered together for proper Liquid Glass blending effects.
///
/// This widget renders all buttons in a single SwiftUI view, allowing them
/// to properly blend together when using glassEffectUnionId.
///
/// On iOS 26+ and macOS 26+, this uses native SwiftUI rendering for proper
/// Liquid Glass effects. For older versions, it falls back to Flutter widgets.
///
/// **Breaking Change in v1.1.0**: This widget now accepts [CNButtonData] models
/// instead of [CNButton] widgets. Use the [CNGlassButtonGroup.fromWidgets]
/// constructor for backward compatibility.
///
/// Example:
/// ```dart
/// CNGlassButtonGroup(
///   buttons: [
///     CNButtonData.icon(
///       icon: CNSFSymbol.house,
///       onPressed: () => print('Home'),
///     ),
///     CNButtonData.icon(
///       icon: CNSFSymbol.gear,
///       onPressed: () => print('Settings'),
///     ),
///     CNButtonData(
///       label: 'More',
///       icon: CNSFSymbol.ellipsis,
///       onPressed: () => print('More'),
///     ),
///   ],
///   axis: Axis.horizontal,
///   spacing: 8.0,
/// )
/// ```
class CNGlassButtonGroup extends StatefulWidget {
  /// Creates a group of glass buttons using data models.
  ///
  /// The [buttons] list contains button data models.
  /// The [axis] determines whether buttons are laid out horizontally (Axis.horizontal)
  /// or vertically (Axis.vertical).
  /// The [spacing] controls the spacing between buttons in the layout (HStack/VStack).
  /// The [spacingForGlass] controls how Liquid Glass effects blend together:
  /// glass shapes closer than it blend into each other. Set it smaller than
  /// [spacing] for buttons that stay separate and blend only when they come
  /// closer. See [spacingForGlass] for the defaults.
  const CNGlassButtonGroup({
    super.key,
    required this.buttons,
    this.axis = Axis.horizontal,
    this.spacing = 8.0,
    this.spacingForGlass,
    this.autoHideOnModal = true,
  }) : _buttonWidgets = null;

  /// Creates a group from existing CNButton widgets.
  ///
  /// This constructor provides backward compatibility with the pre-1.1.0 API.
  /// Prefer using the default constructor with [CNButtonData] for new code.
  ///
  /// @Deprecated('Use the default constructor with CNButtonData instead')
  const CNGlassButtonGroup.fromWidgets({
    super.key,
    required List<CNButton> buttonWidgets,
    this.axis = Axis.horizontal,
    this.spacing = 8.0,
    this.spacingForGlass,
    this.autoHideOnModal = true,
  }) : buttons = const [],
       _buttonWidgets = buttonWidgets;

  /// List of button data models.
  final List<CNButtonData> buttons;

  /// Internal: List of button widgets (for backward compatibility).
  final List<CNButton>? _buttonWidgets;

  /// Layout axis for buttons.
  final Axis axis;

  /// Spacing between buttons.
  final double spacing;

  /// Distance under which the buttons' Liquid Glass shapes blend, passed to
  /// the native `GlassEffectContainer(spacing:)`.
  ///
  /// When null (the default), a horizontal group of 2+ buttons uses 80 so
  /// that the merged glass doesn't pinch between them, and any other group
  /// uses 40.
  ///
  /// A value below [spacing] keeps the buttons apart as separate capsules,
  /// which blend only when they come closer than it, and is used as is. A
  /// value at or above [spacing] merges the buttons; a horizontal group of
  /// 2+ buttons then uses at least 80, so the shape stays a smooth bar.
  /// Changing it, [spacing] or [axis] updates the native group in place.
  final double? spacingForGlass;

  /// When true (default), destroys the native group's PlatformView while a
  /// modal sheet is presented above this widget's host route. Fixes the
  /// iOS hybrid-composition z-order bleed (Issue #53) where host-page
  /// PlatformView pixels can leak through a sheet that also contains
  /// CN-widgets. Requires `CNTabBarRouteObserver()` to be registered in
  /// the app's `navigatorObservers`. No effect on iOS < 26 / non-iOS
  /// (Flutter fallback).
  ///
  /// When false, the native view stays while a modal (a dialog, popup or
  /// sheet) is up, and its Liquid Glass glow is clipped to the view's bounds
  /// from the modal's push until its exit animation ends, so no box shows
  /// around it through the modal's barrier (Issue #124).
  final bool autoHideOnModal;

  /// Returns the effective button count (from data or widgets).
  int get _effectiveButtonCount =>
      _buttonWidgets != null ? _buttonWidgets.length : buttons.length;

  /// Room on the right for a badge, which reaches 6px past the last button.
  /// None when no button shows a badge, so the group's frame is its buttons
  /// and it lines up with what's beside it.
  double get _badgeOverflow {
    final hasBadge = _buttonWidgets != null
        ? _buttonWidgets.any((button) => (button.badgeCount ?? 0) > 0)
        : buttons.any((button) => (button.badgeCount ?? 0) > 0);
    return hasBadge ? 6.0 : 0.0;
  }

  @override
  State<CNGlassButtonGroup> createState() => _CNGlassButtonGroupState();
}

class _CNGlassButtonGroupState extends State<CNGlassButtonGroup>
    with
        ModalHideMixin<CNGlassButtonGroup>,
        HaloContainmentMixin<CNGlassButtonGroup> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  MethodChannel? _channel;
  List<_ButtonSnapshot>? _lastButtonSnapshots;
  Axis? _lastAxis;
  double? _lastSpacing;
  double? _lastSpacingForGlass;
  bool? _lastIsDark;

  // Halo containment (Issues #29 and #124) is driven by
  // HaloContainmentMixin.

  /// Whether we're using widget mode (backward compatibility).
  bool get _usingWidgets => widget._buttonWidgets != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final ch = _channel;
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

  @override
  void didUpdateWidget(covariant CNGlassButtonGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncButtonsToNativeIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    final isIOSOrMacOS =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    final shouldUseNative =
        isIOSOrMacOS && PlatformVersion.shouldUseNativeGlass;

    if (!shouldUseNative) {
      return CNCupertinoScope(child: _buildFlutterFallback(context));
    }

    // Issue #53 fix: while a modal is presented above our host route,
    // destroy the native group's PlatformView so it's removed from the
    // shared iOS PlatformView container (otherwise hybrid-composition
    // z-order desyncs with the sheet's own PlatformViews and pixels bleed
    // through the scrim).
    //
    // The hide path MUST size itself using the same width formula the live
    // build uses — otherwise a bounded-width parent (e.g. Container with
    // explicit width) makes the live widget take `constraints.maxWidth+6`
    // while the placeholder takes the unbounded `estimatedWidth`, the slot
    // visibly shrinks/grows, and surrounding text creeps into the gap.
    // Wrap both paths in a single LayoutBuilder so the placeholder reuses
    // the live build's constraint-aware sizing.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (widget.axis == Axis.horizontal) {
          final totalHeight = _getEffectiveMinHeight() + 3.0;
          final width = constraints.hasBoundedWidth
              ? constraints.maxWidth + widget._badgeOverflow
              : (widget._effectiveButtonCount * 44.0 +
                    ((widget._effectiveButtonCount - 1) * widget.spacing) +
                    widget._badgeOverflow);
          final hidden = maybeHiddenPlaceholder(
            height: totalHeight,
            width: width,
          );
          if (hidden != null) return hidden;
        } else {
          // Match the live vertical build: estimatedHeight is clamped to
          // (44.0, 400.0) inside a LimitedBox. Mirror the clamp here so the
          // placeholder reserves the exact same vertical footprint.
          final rawHeight =
              (widget._effectiveButtonCount * _getEffectiveMinHeight()) +
              ((widget._effectiveButtonCount - 1) * widget.spacing) +
              3.0;
          final totalHeight = rawHeight.clamp(44.0, 400.0);
          final width = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : double.infinity;
          final hidden = maybeHiddenPlaceholder(
            height: totalHeight,
            width: width,
          );
          if (hidden != null) return hidden;
        }
        return wrapWithModalInteractionGuard(_buildNativeGroup(context));
      },
    );
  }

  Widget _buildNativeGroup(BuildContext context) {
    const viewType = 'CupertinoNativeGlassButtonGroup';

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _usingWidgets
          ? Future.wait(
              widget._buttonWidgets!.map(
                (button) => _buttonWidgetToMapAsync(button, context),
              ),
            )
          : Future.wait(
              widget.buttons.map(
                (button) => _buttonDataToMapAsync(button, context),
              ),
            ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          // CRITICAL: reserve the same layout slot the destroy-state
          // placeholder uses. Returning SizedBox.shrink() here collapsed
          // the slot for one frame on every remount (e.g. when a modal
          // sheet finished dismissing) — the text below jumped up then
          // back down, visible as an ugly one-frame blink. Mirror the
          // axis-aware sizing math from the wrapping LayoutBuilder so
          // the pending frame holds the exact same footprint as both
          // the hidden placeholder and the resolved live build.
          return LayoutBuilder(
            builder: (context, constraints) {
              if (widget.axis == Axis.horizontal) {
                final totalHeight = _getEffectiveMinHeight() + 3.0;
                final width = constraints.hasBoundedWidth
                    ? constraints.maxWidth + widget._badgeOverflow
                    : (widget._effectiveButtonCount * 44.0 +
                          ((widget._effectiveButtonCount - 1) *
                              widget.spacing) +
                          widget._badgeOverflow);
                return SizedBox(height: totalHeight, width: width);
              } else {
                final rawHeight =
                    (widget._effectiveButtonCount * _getEffectiveMinHeight()) +
                    ((widget._effectiveButtonCount - 1) * widget.spacing) +
                    3.0;
                final totalHeight = rawHeight.clamp(44.0, 400.0);
                final width = constraints.hasBoundedWidth
                    ? constraints.maxWidth
                    : double.infinity;
                return SizedBox(height: totalHeight, width: width);
              }
            },
          );
        }

        final creationParams = <String, dynamic>{
          'buttons': snapshot.data!,
          'axis': widget.axis == Axis.horizontal ? 'horizontal' : 'vertical',
          'spacing': widget.spacing,
          if (widget.spacingForGlass != null)
            'spacingForGlass': widget.spacingForGlass,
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

        if (widget.axis == Axis.horizontal) {
          final buttonHeight = _getEffectiveMinHeight();
          // Add 3px to height for badge overflow at top (badge is 18px tall, positioned at y=0)
          // Add _badgeOverflow to width for a badge on the right (one extends 6px beyond the last button)
          // Native side offsets buttons by 3px vertically to keep badge within bounds
          final totalHeight = buttonHeight + 3.0;
          return LayoutBuilder(
            builder: (context, constraints) {
              // No ClipRect around the view: one its size would get the
              // native view masked to its bounds under a scaled page,
              // cutting the glass's glow into a box (#156).
              if (constraints.hasBoundedWidth) {
                return SizedBox(
                  width: constraints.maxWidth + widget._badgeOverflow,
                  height: totalHeight,
                  child: platformView,
                );
              } else {
                final estimatedWidth =
                    widget._effectiveButtonCount * 44.0 +
                    ((widget._effectiveButtonCount - 1) * widget.spacing) +
                    widget._badgeOverflow;
                return SizedBox(
                  width: estimatedWidth,
                  height: totalHeight,
                  child: platformView,
                );
              }
            },
          );
        } else {
          final buttonHeight = _getEffectiveMinHeight();
          final estimatedHeight =
              (widget._effectiveButtonCount * buttonHeight) +
              ((widget._effectiveButtonCount - 1) * widget.spacing) +
              3.0; // Add 3px for badge overflow at top
          return LimitedBox(
            maxHeight: estimatedHeight.clamp(44.0, 400.0),
            child: SizedBox(width: double.infinity, child: platformView),
          );
        }
      },
    );
  }

  double _getEffectiveMinHeight() {
    if (_usingWidgets && widget._buttonWidgets!.isNotEmpty) {
      return widget._buttonWidgets!.first.config.minHeight ?? 44.0;
    } else if (widget.buttons.isNotEmpty) {
      return widget.buttons.first.config.minHeight ?? 44.0;
    }
    return 44.0;
  }

  void _onCreated(int id) {
    final channel = MethodChannel('CupertinoNativeGlassButtonGroup_$id');
    _channel = channel;
    _lastIsDark = ThemeHelper.isDark(context);
    resetHaloContainment();
    channel.setMethodCallHandler((call) async {
      if (call.method == 'buttonPressed') {
        final args = call.arguments as Map?;
        final index = args?['index'] as int?;
        final selectedIndex = args?['selectedIndex'] as int?;
        if (index != null &&
            index >= 0 &&
            !_usingWidgets &&
            index < widget.buttons.length) {
          final btn = widget.buttons[index];
          if (btn.isPopup && selectedIndex != null && selectedIndex >= 0) {
            btn.onMenuSelected?.call(selectedIndex);
          } else if (!btn.isPopup) {
            btn.onPressed?.call();
          }
        } else if (index != null &&
            index >= 0 &&
            _usingWidgets &&
            index < widget._buttonWidgets!.length) {
          widget._buttonWidgets![index].onPressed?.call();
        }
      }
    });

    _lastButtonSnapshots = _usingWidgets
        ? widget._buttonWidgets!
              .map((b) => _ButtonSnapshot.fromButtonWidget(b))
              .toList()
        : widget.buttons.map((b) => _ButtonSnapshot.fromButtonData(b)).toList();
    _lastAxis = widget.axis;
    _lastSpacing = widget.spacing;
    _lastSpacingForGlass = widget.spacingForGlass;
  }

  Future<void> _syncButtonsToNativeIfNeeded() async {
    final ch = _channel;
    if (ch == null) return;

    // Capture context before any async operations
    final capturedContext = context;

    final currentSnapshots = _usingWidgets
        ? widget._buttonWidgets!
              .map((b) => _ButtonSnapshot.fromButtonWidget(b))
              .toList()
        : widget.buttons.map((b) => _ButtonSnapshot.fromButtonData(b)).toList();

    final buttonsChanged =
        _lastButtonSnapshots == null ||
        _lastButtonSnapshots!.length != currentSnapshots.length ||
        !_snapshotsEqual(_lastButtonSnapshots!, currentSnapshots);

    final axisChanged = _lastAxis != widget.axis;
    final spacingChanged = _lastSpacing != widget.spacing;
    final spacingForGlassChanged =
        _lastSpacingForGlass != widget.spacingForGlass;

    if (buttonsChanged) {
      if (_lastButtonSnapshots == null ||
          _lastButtonSnapshots!.length != currentSnapshots.length) {
        final buttonsData = _usingWidgets
            ? await Future.wait(
                widget._buttonWidgets!.map(
                  (button) => _buttonWidgetToMapAsync(button, capturedContext),
                ),
              )
            : await Future.wait(
                widget.buttons.map(
                  (button) => _buttonDataToMapAsync(button, capturedContext),
                ),
              );

        await ch.invokeMethod('updateButtons', {'buttons': buttonsData});
      } else {
        for (int i = 0; i < currentSnapshots.length; i++) {
          if (i >= _lastButtonSnapshots!.length ||
              !_lastButtonSnapshots![i].equals(currentSnapshots[i])) {
            if (!mounted) return;
            // ignore: use_build_context_synchronously
            final buttonData = _usingWidgets
                // ignore: use_build_context_synchronously
                ? await _buttonWidgetToMapAsync(
                    widget._buttonWidgets![i],
                    // ignore: use_build_context_synchronously
                    capturedContext,
                  )
                // ignore: use_build_context_synchronously
                : await _buttonDataToMapAsync(
                    widget.buttons[i],
                    // ignore: use_build_context_synchronously
                    capturedContext,
                  );
            if (!mounted) return;
            await ch.invokeMethod('updateButton', {
              'index': i,
              'button': buttonData,
            });
          }
        }
      }
      _lastButtonSnapshots = currentSnapshots;
    }

    if (axisChanged || spacingChanged || spacingForGlassChanged) {
      // Before, these were only recorded, so an existing native group kept
      // the layout it was created with (#201).
      await ch.invokeMethod('updateLayout', {
        'axis': widget.axis == Axis.horizontal ? 'horizontal' : 'vertical',
        'spacing': widget.spacing,
        'spacingForGlass': widget.spacingForGlass,
      });
      _lastAxis = widget.axis;
      _lastSpacing = widget.spacing;
      _lastSpacingForGlass = widget.spacingForGlass;
    }
  }

  bool _snapshotsEqual(List<_ButtonSnapshot> a, List<_ButtonSnapshot> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!a[i].equals(b[i])) return false;
    }
    return true;
  }

  Widget _buildFlutterFallback(BuildContext context) {
    final children = _usingWidgets
        ? _buildWidgetChildren()
        : _buildDataChildren();

    if (widget.axis == Axis.horizontal) {
      return Wrap(
        spacing: widget.spacing,
        runSpacing: widget.spacing,
        children: children,
      );
    } else {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: children
            .map(
              (child) => Padding(
                padding: EdgeInsets.only(bottom: widget.spacing),
                child: child,
              ),
            )
            .toList(),
      );
    }
  }

  List<Widget> _buildWidgetChildren() {
    return widget._buttonWidgets!.map((button) {
      if (button.isIcon) {
        return CNButton.icon(
          icon: button.icon,
          customIcon: button.customIcon,
          imageAsset: button.imageAsset,
          onPressed: button.onPressed,
          enabled: button.enabled,
          tint: button.tint,
          badgeCount: button.badgeCount,
          config: CNButtonConfig(
            width: button.config.width,
            style: button.config.style,
            shrinkWrap: true,
            padding: button.config.padding,
            borderRadius: button.config.borderRadius,
            minHeight: button.config.minHeight,
            imagePadding: button.config.imagePadding,
            imagePlacement: button.config.imagePlacement,
            glassEffectUnionId: button.config.glassEffectUnionId,
            glassEffectId: button.config.glassEffectId,
            glassEffectInteractive: button.config.glassEffectInteractive,
            customIconSize: button.config.customIconSize,
            customIconFit: button.config.customIconFit,
            interaction: button.config.interaction,
          ),
        );
      } else {
        return CNButton(
          label: button.label!,
          customIcon: button.customIcon,
          imageAsset: button.imageAsset,
          onPressed: button.onPressed,
          enabled: button.enabled,
          tint: button.tint,
          config: CNButtonConfig(
            width: button.config.width,
            style: button.config.style,
            shrinkWrap: true,
            padding: button.config.padding,
            borderRadius: button.config.borderRadius,
            minHeight: button.config.minHeight,
            imagePadding: button.config.imagePadding,
            imagePlacement: button.config.imagePlacement,
            glassEffectUnionId: button.config.glassEffectUnionId,
            glassEffectId: button.config.glassEffectId,
            glassEffectInteractive: button.config.glassEffectInteractive,
            customIconSize: button.config.customIconSize,
            customIconFit: button.config.customIconFit,
            interaction: button.config.interaction,
          ),
        );
      }
    }).toList();
  }

  List<Widget> _buildDataChildren() {
    return widget.buttons.map((data) {
      if (data.isPopup) {
        final items = data.popupItems!
            .map(
              (e) => CNPopupMenuItem(
                label: e.label,
                icon: e.sfSymbol != null && e.sfSymbol!.isNotEmpty
                    ? CNSymbol(e.sfSymbol!, size: 18)
                    : null,
              ),
            )
            .toList();
        return CNPopupMenuButton.icon(
          buttonIcon: data.icon,
          buttonCustomIcon: data.customIcon,
          buttonCustomIconFit: data.config.customIconFit,
          items: items,
          onSelected: data.onMenuSelected!,
          tint: data.tint,
          buttonStyle: data.config.style,
        );
      }
      if (data.isIcon) {
        return CNButton.icon(
          icon: data.icon,
          customIcon: data.customIcon,
          imageAsset: data.imageAsset,
          onPressed: data.onPressed,
          enabled: data.enabled,
          tint: data.tint,
          badgeCount: data.badgeCount,
          config: CNButtonConfig(
            width: data.config.width,
            style: data.config.style,
            shrinkWrap: true,
            padding: data.config.padding,
            borderRadius: data.config.borderRadius,
            minHeight: data.config.minHeight,
            imagePadding: data.config.imagePadding,
            imagePlacement:
                data.config.imagePlacement ?? CNImagePlacement.leading,
            glassEffectUnionId: data.config.glassEffectUnionId,
            glassEffectId: data.config.glassEffectId,
            glassEffectInteractive: data.config.glassEffectInteractive,
            customIconSize: data.config.customIconSize,
            customIconFit: data.config.customIconFit,
            interaction: data.config.interaction,
          ),
        );
      } else {
        return CNButton(
          label: data.label!,
          icon: data.icon,
          customIcon: data.customIcon,
          imageAsset: data.imageAsset,
          onPressed: data.onPressed,
          enabled: data.enabled,
          tint: data.tint,
          config: CNButtonConfig(
            width: data.config.width,
            style: data.config.style,
            shrinkWrap: true,
            padding: data.config.padding,
            borderRadius: data.config.borderRadius,
            minHeight: data.config.minHeight,
            imagePadding: data.config.imagePadding,
            imagePlacement:
                data.config.imagePlacement ?? CNImagePlacement.leading,
            glassEffectUnionId: data.config.glassEffectUnionId,
            glassEffectId: data.config.glassEffectId,
            glassEffectInteractive: data.config.glassEffectInteractive,
            customIconSize: data.config.customIconSize,
            customIconFit: data.config.customIconFit,
            interaction: data.config.interaction,
          ),
        );
      }
    }).toList();
  }

  Future<Map<String, dynamic>> _buttonDataToMapAsync(
    CNButtonData button,
    BuildContext context,
  ) async {
    final iconColorArgb = button.imageAsset?.color != null
        ? resolveColorToArgb(button.imageAsset!.color, context)
        : (button.icon?.color != null
              ? resolveColorToArgb(button.icon!.color, context)
              : null);
    final tintArgb = button.tint != null
        ? resolveColorToArgb(button.tint, context)
        : null;

    // A custom icon is drawn at `customIconSize` (#251), as CNButton draws it.
    final customIconSize = button.customIcon == null
        ? null
        : button.config.customIconSize ?? button.icon?.size ?? 20.0;
    Uint8List? iconBytes;
    if (button.customIcon != null) {
      iconBytes = await iconDataToImageBytes(
        button.customIcon!,
        size: customIconSize!,
        fit: button.config.customIconFit,
      );
    }

    Uint8List? imageBytes;
    String? imageFormat;
    String? resolvedAssetPath;
    if (button.imageAsset != null) {
      resolvedAssetPath = await resolveAssetPathForPixelRatio(
        button.imageAsset!.assetPath,
      );
      imageBytes = button.imageAsset!.imageData;
      imageFormat =
          button.imageAsset!.imageFormat ??
          detectImageFormat(resolvedAssetPath, button.imageAsset!.imageData);
    }

    final iconSize = button.imageAsset?.size ?? button.icon?.size ?? 20.0;

    return {
      if (button.label != null) 'label': button.label,
      if (button.icon != null) 'iconName': button.icon!.name,
      if (button.icon != null) 'iconSize': button.icon!.size,
      if (button.icon?.weight != null) 'iconWeight': button.icon!.weight!.name,
      if (button.imageAsset != null) 'iconSize': iconSize,
      if (button.icon == null &&
          button.imageAsset == null &&
          customIconSize != null)
        'iconSize': customIconSize,
      if (iconColorArgb != null) 'iconColor': iconColorArgb,
      if (iconBytes != null) 'iconBytes': iconBytes,
      if (imageBytes != null) 'imageBytes': imageBytes,
      if (imageFormat != null) 'imageFormat': imageFormat,
      if (button.imageAsset != null && button.imageAsset!.assetPath.isNotEmpty)
        'assetPath': resolvedAssetPath ?? button.imageAsset!.assetPath,
      'enabled': button.enabled,
      if (tintArgb != null) 'tint': tintArgb,
      if (button.badgeCount != null) 'badgeCount': button.badgeCount,
      'minHeight': button.config.minHeight ?? 44.0,
      'style': button.config.style.name,
      if (button.config.glassEffectUnionId != null)
        'glassEffectUnionId': button.config.glassEffectUnionId,
      if (button.config.glassEffectId != null)
        'glassEffectId': button.config.glassEffectId,
      'glassEffectInteractive': button.config.glassEffectInteractive,
      'interaction': button.config.interaction,
      if (button.config.borderRadius != null)
        'borderRadius': button.config.borderRadius,
      if (button.config.padding != null) ...{
        if (button.config.padding!.top != 0.0)
          'paddingTop': button.config.padding!.top,
        if (button.config.padding!.bottom != 0.0)
          'paddingBottom': button.config.padding!.bottom,
        if (button.config.padding!.left != 0.0)
          'paddingLeft': button.config.padding!.left,
        if (button.config.padding!.right != 0.0)
          'paddingRight': button.config.padding!.right,
        if (button.config.padding!.left == button.config.padding!.right &&
            button.config.padding!.left != 0.0)
          'paddingHorizontal': button.config.padding!.left,
        if (button.config.padding!.top == button.config.padding!.bottom &&
            button.config.padding!.top != 0.0)
          'paddingVertical': button.config.padding!.top,
      },
      if (button.config.minHeight != null) 'minHeight': button.config.minHeight,
      if (button.config.imagePadding != null)
        'imagePadding': button.config.imagePadding,
      if (button.isPopup) ...{
        'menuLabels': button.popupItems!.map((e) => e.label).toList(),
        'menuSfSymbols': button.popupItems!
            .map((e) => e.sfSymbol ?? '')
            .toList(),
      },
    };
  }

  Future<Map<String, dynamic>> _buttonWidgetToMapAsync(
    CNButton button,
    BuildContext context,
  ) async {
    final iconColorArgb = button.imageAsset?.color != null
        ? resolveColorToArgb(button.imageAsset!.color, context)
        : (button.icon?.color != null
              ? resolveColorToArgb(button.icon!.color, context)
              : null);
    final tintArgb = button.tint != null
        ? resolveColorToArgb(button.tint, context)
        : null;

    // A custom icon is drawn at `customIconSize` (#251), as CNButton draws it.
    final customIconSize = button.customIcon == null
        ? null
        : button.config.customIconSize ?? button.icon?.size ?? 20.0;
    Uint8List? iconBytes;
    if (button.customIcon != null) {
      iconBytes = await iconDataToImageBytes(
        button.customIcon!,
        size: customIconSize!,
        fit: button.config.customIconFit,
      );
    }

    Uint8List? imageBytes;
    String? imageFormat;
    String? resolvedAssetPath;
    if (button.imageAsset != null) {
      resolvedAssetPath = await resolveAssetPathForPixelRatio(
        button.imageAsset!.assetPath,
      );
      imageBytes = button.imageAsset!.imageData;
      imageFormat =
          button.imageAsset!.imageFormat ??
          detectImageFormat(resolvedAssetPath, button.imageAsset!.imageData);
    }

    final iconSize = button.imageAsset?.size ?? button.icon?.size ?? 20.0;

    return {
      if (button.label != null) 'label': button.label,
      if (button.icon != null) 'iconName': button.icon!.name,
      if (button.icon != null) 'iconSize': button.icon!.size,
      if (button.icon?.weight != null) 'iconWeight': button.icon!.weight!.name,
      if (button.imageAsset != null) 'iconSize': iconSize,
      if (button.icon == null &&
          button.imageAsset == null &&
          customIconSize != null)
        'iconSize': customIconSize,
      if (iconColorArgb != null) 'iconColor': iconColorArgb,
      if (iconBytes != null) 'iconBytes': iconBytes,
      if (imageBytes != null) 'imageBytes': imageBytes,
      if (imageFormat != null) 'imageFormat': imageFormat,
      if (button.imageAsset != null && button.imageAsset!.assetPath.isNotEmpty)
        'assetPath': resolvedAssetPath ?? button.imageAsset!.assetPath,
      'enabled': button.enabled,
      if (tintArgb != null) 'tint': tintArgb,
      if (button.badgeCount != null) 'badgeCount': button.badgeCount,
      'minHeight': button.config.minHeight ?? 44.0,
      'style': button.config.style.name,
      if (button.config.glassEffectUnionId != null)
        'glassEffectUnionId': button.config.glassEffectUnionId,
      if (button.config.glassEffectId != null)
        'glassEffectId': button.config.glassEffectId,
      'glassEffectInteractive': button.config.glassEffectInteractive,
      'interaction': button.config.interaction,
      if (button.config.borderRadius != null)
        'borderRadius': button.config.borderRadius,
      if (button.config.padding != null) ...{
        if (button.config.padding!.top != 0.0)
          'paddingTop': button.config.padding!.top,
        if (button.config.padding!.bottom != 0.0)
          'paddingBottom': button.config.padding!.bottom,
        if (button.config.padding!.left != 0.0)
          'paddingLeft': button.config.padding!.left,
        if (button.config.padding!.right != 0.0)
          'paddingRight': button.config.padding!.right,
        if (button.config.padding!.left == button.config.padding!.right &&
            button.config.padding!.left != 0.0)
          'paddingHorizontal': button.config.padding!.left,
        if (button.config.padding!.top == button.config.padding!.bottom &&
            button.config.padding!.top != 0.0)
          'paddingVertical': button.config.padding!.top,
      },
      if (button.config.minHeight != null) 'minHeight': button.config.minHeight,
      if (button.config.imagePadding != null)
        'imagePadding': button.config.imagePadding,
    };
  }
}

/// Snapshot of button properties for change detection
class _ButtonSnapshot {
  final String? label;
  final String? iconName;
  final double? iconSize;
  final int? iconColor;
  final String? imageAssetPath;
  final int? imageAssetDataLength;
  final double? imageAssetSize;
  final int? imageAssetColor;
  final int? customIconHash;
  final String? customIconLook;
  final String style;
  final bool enabled;
  final bool interaction;
  final int? tint;
  final int? badgeCount;
  final String? menuLabelsKey;

  _ButtonSnapshot({
    this.label,
    this.iconName,
    this.iconSize,
    this.iconColor,
    this.imageAssetPath,
    this.imageAssetDataLength,
    this.imageAssetSize,
    this.imageAssetColor,
    this.customIconHash,
    this.customIconLook,
    required this.style,
    required this.enabled,
    required this.interaction,
    this.tint,
    this.badgeCount,
    this.menuLabelsKey,
  });

  factory _ButtonSnapshot.fromButtonWidget(CNButton button) {
    return _ButtonSnapshot(
      label: button.label,
      iconName: button.icon?.name,
      iconSize: button.icon?.size,
      iconColor: button.icon?.color?.toARGB32(),
      imageAssetPath: button.imageAsset?.assetPath,
      imageAssetDataLength: button.imageAsset?.imageData?.length,
      imageAssetSize: button.imageAsset?.size,
      imageAssetColor: button.imageAsset?.color?.toARGB32(),
      customIconHash: button.customIcon?.hashCode,
      customIconLook: button.customIcon == null
          ? null
          : '${button.config.customIconSize}|${button.config.customIconFit.name}',
      style: button.config.style.name,
      enabled: button.enabled,
      interaction: button.config.interaction,
      tint: button.tint?.toARGB32(),
      badgeCount: button.badgeCount,
      menuLabelsKey: null,
    );
  }

  factory _ButtonSnapshot.fromButtonData(CNButtonData button) {
    return _ButtonSnapshot(
      label: button.label,
      iconName: button.icon?.name,
      iconSize: button.icon?.size,
      iconColor: button.icon?.color?.toARGB32(),
      imageAssetPath: button.imageAsset?.assetPath,
      imageAssetDataLength: button.imageAsset?.imageData?.length,
      imageAssetSize: button.imageAsset?.size,
      imageAssetColor: button.imageAsset?.color?.toARGB32(),
      customIconHash: button.customIcon?.hashCode,
      customIconLook: button.customIcon == null
          ? null
          : '${button.config.customIconSize}|${button.config.customIconFit.name}',
      style: button.config.style.name,
      enabled: button.enabled,
      interaction: button.config.interaction,
      tint: button.tint?.toARGB32(),
      badgeCount: button.badgeCount,
      menuLabelsKey: button.popupItems?.map((e) => e.label).join('|'),
    );
  }

  bool equals(_ButtonSnapshot other) {
    return label == other.label &&
        iconName == other.iconName &&
        iconSize == other.iconSize &&
        iconColor == other.iconColor &&
        imageAssetPath == other.imageAssetPath &&
        imageAssetDataLength == other.imageAssetDataLength &&
        imageAssetSize == other.imageAssetSize &&
        imageAssetColor == other.imageAssetColor &&
        customIconHash == other.customIconHash &&
        customIconLook == other.customIconLook &&
        style == other.style &&
        enabled == other.enabled &&
        interaction == other.interaction &&
        tint == other.tint &&
        badgeCount == other.badgeCount &&
        menuLabelsKey == other.menuLabelsKey;
  }
}
