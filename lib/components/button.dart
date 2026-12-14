/// Native Cupertino button component with Liquid Glass support.
///
/// This library provides [CNButton], a Flutter widget that renders native
/// iOS/macOS buttons with full support for Liquid Glass effects on iOS 26+.
///
/// {@category Components}
library;

import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../channel/params.dart';
import '../style/button_style.dart';
import '../style/glass_effect.dart';
import '../style/icon_fit.dart';
import '../style/image_placement.dart';
import '../style/sf_symbol.dart';
import '../utils/cupertino_ui_bridge.dart';
import '../utils/icon_renderer.dart';
import '../utils/modal_hide_mixin.dart';
import '../utils/optional_method_call.dart';
import '../utils/slice_bridge.dart';
import '../utils/theme_helper.dart';
import '../utils/version_detector.dart';
import 'icon.dart';

/// Configuration for CNButton with default values.
class CNButtonConfig {
  /// Padding around the button's content.
  ///
  /// When null, the native button keeps the style's own insets. A side set
  /// to 0 also keeps the style's inset on that side.
  ///
  /// On iOS and macOS, the top and bottom padding apply to a button with a
  /// label, and its height grows to fit the label and that padding (at
  /// least [minHeight], or 44). An icon-only button is sized by [width]
  /// and [minHeight].
  final EdgeInsets? padding;

  /// The space between the button's edges and its content, on every side,
  /// zeros included (#169). It takes the place of [padding].
  ///
  /// Unlike [padding], where a side set to 0 keeps the style's inset, a 0
  /// here is 0: [EdgeInsetsDirectional.zero] makes the button end where its
  /// label does. `start` and `end` follow the button's direction. A top or
  /// bottom other than 0 grows a button with a label as [padding] does. On
  /// macOS the bezel draws its own margins, so only extra space on the
  /// sides applies there. Not applied to a button in a glass effect union
  /// ([glassEffectUnionId], [glassEffectId]).
  final EdgeInsetsDirectional? contentPadding;

  /// Border radius for button corners.
  /// If null, uses capsule shape (always round).
  final double? borderRadius;

  /// Minimum height for the button.
  final double? minHeight;

  /// Padding between image and text (spacing in HStack).
  final double? imagePadding;

  /// Image placement relative to text when both are present.
  final CNImagePlacement imagePlacement;

  /// Visual style to apply.
  final CNButtonStyle style;

  /// Fixed width used in icon/round mode.
  final double? width;

  /// If true, sizes the control to its intrinsic width.
  final bool shrinkWrap;

  /// Optional ID for glass effect union.
  ///
  /// When multiple buttons share the same `glassEffectUnionId`, they will
  /// be combined into a single unified Liquid Glass effect. This is useful
  /// for creating grouped button effects that appear as one cohesive shape.
  ///
  /// Only applies on iOS 26+ and macOS 26+ when using glass styles.
  final String? glassEffectUnionId;

  /// Optional ID for glass effect morphing transitions.
  ///
  /// When a button with a `glassEffectId` appears or disappears within a
  /// glass effect container, it will morph into/out of other buttons with
  /// the same ID or nearby buttons. This enables smooth transitions.
  ///
  /// Only applies on iOS 26+ and macOS 26+ when using glass styles.
  final String? glassEffectId;

  /// Whether to make the glass effect interactive.
  ///
  /// Interactive glass effects respond to touch and pointer interactions
  /// in real time, providing the same responsive reactions that glass
  /// provides to standard buttons.
  ///
  /// Only applies on iOS 26+ and macOS 26+ when using glass styles.
  final bool glassEffectInteractive;

  /// Maximum number of lines for button text.
  ///
  /// Defaults to 1 to prevent text wrapping. Set to null for unlimited lines.
  /// When limited, text will be truncated with ellipsis if too long.
  final int? maxLines;

  /// Size for custom icons (when using `customIcon`).
  ///
  /// If null, defaults to 20.0 points.
  /// This only affects custom icons from IconData (CupertinoIcons, Icons, etc.).
  /// For SF Symbols, use [CNSymbol.size]. For image assets, use [CNImageAsset.size].
  final double? customIconSize;

  /// How a `customIcon` fills its [customIconSize] square: its visible ink
  /// ([CNIconFit.ink], the default) or its em box, as Flutter's `Icon` draws
  /// it ([CNIconFit.emBox]), so narrow glyphs keep the proportions their font
  /// gives them.
  final CNIconFit customIconFit;

  /// Whether the button responds to user interaction.
  ///
  /// When false, the button will not be tappable or respond to touches,
  /// but will maintain its normal visual appearance (no opacity change).
  /// This is different from [CNButton.enabled] which also applies
  /// the system's disabled visual styling.
  ///
  /// Defaults to true.
  final bool interaction;

  /// Optional custom font family for the button label.
  ///
  /// The font must be registered in the app's `Info.plist` (iOS) or as
  /// a Flutter font asset. When null, the system default for the
  /// selected [style] is used.
  final String? labelFontFamily;

  /// Optional font size (in points) for the button label.
  ///
  /// When null, the system default for the selected [style] is used
  /// (typically 17pt body font on iOS).
  final double? labelFontSize;

  /// Optional explicit color for the button label.
  ///
  /// When null, the label uses the configuration's natural foreground:
  /// [CNButton.tint] for non-filled styles, white for filled /
  /// borderedProminent / prominentGlass / prominentClearGlass.
  /// Set this to override that decision. The same colour is used on light
  /// and on dark glass; use [labelColorLight] and [labelColorDark] for one
  /// colour each. A button with a `glassEffectUnionId` or `glassEffectId`
  /// ignores it.
  final Color? labelColor;

  /// The label colour while the button has a light appearance: on glass
  /// that is light (over light content), or in light mode for the other
  /// styles.
  ///
  /// Liquid Glass picks a light or dark appearance from what is behind it,
  /// and the label switches with it, as the default label does. On macOS
  /// the glass keeps the window's appearance, so the pair follows light and
  /// dark mode. Without this, the light side uses [labelColor], else the
  /// style's colour. A button with a `glassEffectUnionId` or
  /// `glassEffectId` ignores it.
  final Color? labelColorLight;

  /// The label colour while the button has a dark appearance: on glass that
  /// is dark (over dark content), or in dark mode for the other styles.
  ///
  /// Without this, the dark side uses [labelColor], else the style's colour.
  /// See [labelColorLight].
  final Color? labelColorDark;

  /// Optional weight for the button label.
  ///
  /// When null, uses the system default weight for the selected [style].
  final FontWeight? labelFontWeight;

  /// Whether a change of the button's size eases to the new size instead of
  /// jumping, for example when a shrink-wrapped button gets a wider label.
  ///
  /// The new label shows at once, whole, and the button grows or shrinks
  /// around it over [sizeAnimationDuration] with [sizeAnimationCurve].
  /// Defaults to false.
  final bool animateSizeChanges;

  /// How long a size change takes with [animateSizeChanges]. Defaults to
  /// 200 ms.
  final Duration sizeAnimationDuration;

  /// The curve of a size change with [animateSizeChanges]. Defaults to
  /// [Curves.easeOut].
  final Curve sizeAnimationCurve;

  /// Whether the button takes the light or the dark look (#187).
  ///
  /// Defaults to [CNGlassAppearance.adaptive], which follows the app's
  /// brightness. [CNGlassAppearance.light] keeps a light button in a dark
  /// app, and [CNGlassAppearance.dark] a dark one in a light app, as
  /// [LiquidGlassConfig.appearance] does for a [LiquidGlassContainer]. For
  /// the glass styles that is the glass; the system colours of the other
  /// styles follow it too. The label follows the look, so with
  /// [CNGlassAppearance.light] it takes [labelColorLight].
  ///
  /// On iOS 26 (seen on 26.0 and 26.2) the system still switches glass less
  /// than about 65 pt on its shorter side by itself: light glass turns dark
  /// while near-black content is behind it, and dark glass turns light over
  /// near-white content, and the label switches with it. A button is 44 pt
  /// high, so this applies unless [minHeight] is 66 or more: such a button
  /// keeps the look you choose over any content. On iOS 27 and macOS the
  /// glass keeps it at any size. See [CNGlassAppearance].
  ///
  /// Colours given as [CupertinoDynamicColor] (a tint, [labelColor]) are
  /// resolved with the app's brightness. Applies to the native button (iOS
  /// 26 and later, macOS).
  final CNGlassAppearance appearance;

  /// Creates a configuration for [CNButton].
  const CNButtonConfig({
    this.padding,
    this.contentPadding,
    this.borderRadius,
    this.minHeight,
    this.imagePadding,
    this.imagePlacement = CNImagePlacement.leading,
    this.style = CNButtonStyle.glass,
    this.width,
    this.shrinkWrap = false,
    this.glassEffectUnionId,
    this.glassEffectId,
    this.glassEffectInteractive = true,
    this.maxLines = 1,
    this.customIconSize,
    this.customIconFit = CNIconFit.ink,
    this.interaction = true,
    this.labelFontFamily,
    this.labelFontSize,
    this.labelColor,
    this.labelColorLight,
    this.labelColorDark,
    this.labelFontWeight,
    this.animateSizeChanges = false,
    this.sizeAnimationDuration = const Duration(milliseconds: 200),
    this.sizeAnimationCurve = Curves.easeOut,
    this.appearance = CNGlassAppearance.adaptive,
  });
}

/// A Cupertino-native push button.
///
/// Embeds a native UIButton on iOS 26+ and an NSButton on every macOS for
/// authentic visuals and behavior. Falls back to [CupertinoButton] on iOS
/// before 26 and on other platforms.
///
/// All buttons are round by default: an icon-only button is a circle, a
/// button with a label a capsule. Use [config] to customize appearance.
///
/// On macOS the glass styles use the system's glass bezel from macOS 26;
/// before that every style but [CNButtonStyle.plain] is a standard push
/// button, filled with [tint] for the prominent styles.
class CNButton extends StatefulWidget {
  /// Creates a text button variant of [CNButton].
  ///
  /// Can optionally include an [icon] to create a button with both text and icon.
  const CNButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.enabled = true,
    this.tint,
    this.customIcon,
    this.imageAsset,
    this.config = const CNButtonConfig(),
    this.autoHideOnModal = true,
    this.semanticLabel,
  }) : badgeCount = null,
       super();

  /// Creates a round, icon-only variant of [CNButton].
  ///
  /// When padding, width, and minHeight are not provided in [config],
  /// the button will be automatically sized to be circular based on the icon size.
  ///
  /// At least one of [icon], [customIcon], or [imageAsset] must be provided.
  ///
  /// Optionally, a [badgeCount] can be provided to display a notification badge
  /// on the button (displayed as "99+" for counts > 99).
  const CNButton.icon({
    super.key,
    this.icon,
    this.customIcon,
    this.imageAsset,
    this.onPressed,
    this.enabled = true,
    this.tint,
    this.badgeCount,
    this.config = const CNButtonConfig(style: CNButtonStyle.glass),
    this.autoHideOnModal = true,
    this.semanticLabel,
  }) : label = null,
       assert(
         icon != null || customIcon != null || imageAsset != null,
         'At least one of icon, customIcon, or imageAsset must be provided',
       ),
       super();

  /// Button text (null in icon-only mode).
  final String? label; // null in icon-only mode
  /// Optional button icon (SF Symbol).
  /// Can be used together with [label] to create a button with both text and icon.
  /// Priority: [imageAsset] > [customIcon] > [icon]
  final CNSymbol? icon;

  /// Optional custom icon from CupertinoIcons, Icons, or any IconData.
  /// If provided, this takes precedence over [icon] but not [imageAsset].
  final IconData? customIcon;

  /// Optional image asset (SVG, PNG, etc.) for the button icon.
  /// If provided, this takes precedence over [icon] and [customIcon].
  final CNImageAsset? imageAsset;

  /// Callback when pressed.
  final VoidCallback? onPressed;

  /// Whether the control is interactive and tappable.
  final bool enabled;

  /// Accent/tint color.
  final Color? tint;

  /// Optional badge count to display on icon buttons.
  ///
  /// Displays a notification badge with the count on the top-right corner
  /// of the button. Counts > 99 are displayed as "99+".
  /// Only applicable to icon-only buttons (CNButton.icon).
  final int? badgeCount;

  /// Button configuration.
  final CNButtonConfig config;

  /// When true (default), destroys the native button's PlatformView while a
  /// modal sheet is presented above this widget's host route. Fixes the
  /// iOS hybrid-composition z-order bleed (Issue #53) where a host-page
  /// CNButton's pixels leak through a sheet that also contains a CN-widget.
  /// Requires `CNTabBarRouteObserver()` to be registered in the app's
  /// `navigatorObservers`. No effect on iOS < 26 / non-iOS (Flutter fallback).
  ///
  /// When false, the native view stays while a modal (a dialog, popup or
  /// sheet) is up, and its Liquid Glass glow is clipped to the view's bounds
  /// from the modal's push until its exit animation ends, so no box shows
  /// around it through the modal's barrier (Issue #124).
  final bool autoHideOnModal;

  /// What VoiceOver reads for the button.
  ///
  /// Without it, VoiceOver reads [label], or for an icon-only button the SF
  /// Symbol's built-in name — which describes the picture, not the action
  /// (`moon` is read as "do not disturb"). Set it on every icon-only button.
  final String? semanticLabel;

  /// Whether this instance is configured as the icon variant.
  bool get isIcon => icon != null || customIcon != null || imageAsset != null;

  /// Whether the button is round (always true).
  bool get round => true;

  @override
  State<CNButton> createState() => _CNButtonState();
}

class _CNButtonState extends State<CNButton>
    with ModalHideMixin<CNButton>, HaloContainmentMixin<CNButton> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  MethodChannel? _channel;
  bool? _lastIsDark;
  CNGlassAppearance? _lastAppearance;
  int? _lastTint;
  String? _lastTitle;
  String? _lastIconName;
  double? _lastIconSize;
  CNSymbolWeight? _lastIconWeight;
  int? _lastIconColor;
  double? _intrinsicWidth;
  double? _intrinsicHeight;
  CNButtonStyle? _lastStyle;
  CNImagePlacement? _lastImagePlacement;
  double? _lastImagePadding;
  EdgeInsets? _lastPadding;
  EdgeInsetsDirectional? _lastContentPadding;
  String? _lastImageAssetPath;
  Uint8List? _lastImageAssetData;
  IconData? _lastCustomIcon;
  // The custom icon's size and fit, the other things its bytes depend on.
  String? _lastCustomIconLook;
  int? _lastBadgeCount;
  bool? _lastInteraction;
  String? _lastSemanticLabel;
  String? _lastLabelFontFamily;
  double? _lastLabelFontSize;
  int? _lastLabelColor;
  int? _lastLabelColorLight;
  int? _lastLabelColorDark;
  int? _lastLabelFontWeight;
  Offset? _downPosition;
  bool _pressed = false;

  /// Whether the last layout sized the button to its label (shrink-wrapped
  /// or in an unbounded row), so a new label changes its width.
  bool _sizedToLabel = false;

  /// The width and height the last layout gave the button.
  double? _laidOutWidth;
  double? _laidOutHeight;

  /// Whether the last layout used a measured size, not the placeholder, so
  /// a size change after it may animate.
  bool _laidOutMeasured = false;

  /// Sizes measured natively, by everything that sets them (see
  /// [_sizeKey]), so a button built again with a label it had before takes
  /// its size from the first frame (#154).
  static final Map<String, Size> _measuredSizes = <String, Size>{};

  /// The [_measuredSizes] key for [label] with the current options.
  String _sizeKey(String? label) {
    final c = widget.config;
    return [
      defaultTargetPlatform.name,
      c.style.name,
      c.padding,
      c.contentPadding,
      c.minHeight,
      c.imagePlacement.name,
      c.imagePadding,
      c.labelFontFamily,
      c.labelFontSize,
      c.labelFontWeight?.value,
      widget.icon?.name,
      widget.icon?.size,
      widget.imageAsset?.assetPath,
      widget.imageAsset?.size,
      widget.customIcon?.codePoint,
      c.customIconSize,
      MediaQuery.maybeTextScalerOf(context)?.scale(17),
      label,
    ].join('|');
  }

  Size? _measuredSize(String? label) =>
      label == null ? null : _measuredSizes[_sizeKey(label)];

  void _rememberSize(String key, Size size) {
    _measuredSizes.remove(key);
    _measuredSizes[key] = size;
    if (_measuredSizes.length > 256) {
      _measuredSizes.remove(_measuredSizes.keys.first);
    }
  }

  String get _customIconLook =>
      '${widget.config.customIconSize}|${widget.config.customIconFit.name}';

  bool get _hasImage =>
      widget.imageAsset != null ||
      widget.customIcon != null ||
      widget.icon != null;

  bool get _imageAboveOrBelow =>
      _hasImage &&
      (widget.config.imagePlacement == CNImagePlacement.top ||
          widget.config.imagePlacement == CNImagePlacement.bottom);

  bool get _hasVerticalPadding {
    final exact = widget.config.contentPadding;
    if (exact != null) {
      return widget.label != null && (exact.top != 0 || exact.bottom != 0);
    }
    final padding = widget.config.padding;
    return widget.label != null &&
        padding != null &&
        (padding.top != 0 || padding.bottom != 0);
  }

  /// Whether a button with a label takes its height from its content: an
  /// image above or below the label, or vertical padding (#154).
  bool get _heightFollowsContent =>
      widget.label != null && (_imageAboveOrBelow || _hasVerticalPadding);

  /// The height a button with a label takes for a content [height].
  double _labelButtonHeight(double? height) {
    final base = widget.config.minHeight ?? 44.0;
    if (_imageAboveOrBelow) return height ?? base;
    if (_hasVerticalPadding) return math.max(base, height ?? 0);
    return base;
  }

  /// The `atWidth` / `atHeight` arguments that hold a native change until
  /// the layout for [size] reaches the view.
  Map<String, double> _sizeArgs(Size size) {
    final height = _labelButtonHeight(size.height);
    return {
      // Any change: a frame even a fraction of a point narrower than the
      // label needs truncates it.
      if (_sizedToLabel && size.width != (_laidOutWidth ?? size.width))
        'atWidth': size.width,
      if (_heightFollowsContent && height != (_laidOutHeight ?? height))
        'atHeight': height,
    };
  }

  // Halo containment (Issues #29 and #124) is driven by
  // HaloContainmentMixin: on while the route animates, and while a modal is
  // up over a button that stays mounted (autoHideOnModal: false).

  bool get _isDark => ThemeHelper.isDark(context);

  /// Regular and clear glass resolve their content foreground from the
  /// material's automatic appearance, so no accent fallback is applied.
  /// Other styles keep the primary fallback.
  Color? get _effectiveTint {
    final tint = widget.tint;
    if (tint != null ||
        (widget.config.style != CNButtonStyle.glass &&
            widget.config.style != CNButtonStyle.clearGlass)) {
      return tint ?? ThemeHelper.getPrimaryColor(context);
    }
    return null;
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CNButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.appearance != widget.config.appearance) {
      _syncBrightnessIfNeeded();
    }
    _syncPropsToNativeIfNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
    _syncPropsToNativeIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    // Check if we should use native platform view
    final isIOSOrMacOS =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    // An NSButton on every macOS (its glass bezel needs macOS 26), a
    // UIButton on iOS 26+.
    final shouldUseNative =
        isIOSOrMacOS && PlatformVersion.shouldUseNativeControls;

    // Fallback to Flutter implementation for non-iOS/macOS or iOS < 26
    if (!shouldUseNative) {
      // For non-iOS/macOS, use Material design fallback
      if (!isIOSOrMacOS) {
        return CNCupertinoScope(child: _buildMaterialFallback(context));
      }

      // For iOS < 26, use Cupertino widgets
      return CNCupertinoScope(child: _buildCupertinoFallback(context));
    }

    // Priority: imageAsset > customIcon > icon

    // Handle image asset (highest priority)
    if (widget.imageAsset != null) {
      return FutureBuilder<String>(
        future: resolveAssetPathForPixelRatio(widget.imageAsset!.assetPath),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            final defaultHeight = widget.config.minHeight ?? 44.0;
            return SizedBox(
              height: defaultHeight,
              width: widget.config.width ?? defaultHeight,
            );
          }
          // Create a new CNImageAsset with resolved path
          final resolvedImageAsset = CNImageAsset(
            snapshot.data!,
            size: widget.imageAsset!.size,
            color: widget.imageAsset!.color,
            imageFormat: widget.imageAsset!.imageFormat,
            imageData: widget.imageAsset!.imageData,
            mode: widget.imageAsset!.mode,
            gradient: widget.imageAsset!.gradient,
          );
          return _buildNativeButton(context, imageAsset: resolvedImageAsset);
        },
      );
    }

    // Handle custom icon (medium priority)
    if (widget.customIcon != null) {
      final customIconSize = widget.config.customIconSize ?? 20.0;
      return FutureBuilder<Uint8List?>(
        future: iconDataToImageBytes(
          widget.customIcon!,
          size: customIconSize,
          fit: widget.config.customIconFit,
        ),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            final defaultHeight = widget.config.minHeight ?? 44.0;
            return SizedBox(
              height: defaultHeight,
              width: widget.config.width ?? defaultHeight,
            );
          }
          return _buildNativeButton(context, customIconBytes: snapshot.data);
        },
      );
    }

    // Handle SF Symbol (lowest priority)
    return _buildNativeButton(context, customIconBytes: null);
  }

  Widget _buildNativeButton(
    BuildContext context, {
    Uint8List? customIconBytes,
    CNImageAsset? imageAsset,
  }) {
    const viewType = 'CupertinoNativeButton';

    // Determine which source to use and build parameters accordingly
    String iconName = '';
    Uint8List? imageData;
    String? imageFormat;
    String? assetPath;
    double iconSize = 20.0;
    Color? iconColor;
    CNSymbolRenderingMode? iconMode;
    bool? iconGradient;
    List<Color>? paletteColors;

    if (imageAsset != null) {
      // Image asset takes precedence
      // Asset path is already resolved by FutureBuilder
      assetPath = imageAsset.assetPath;
      imageData = imageAsset.imageData;
      // Auto-detect format if not provided
      imageFormat =
          imageAsset.imageFormat ??
          detectImageFormat(imageAsset.assetPath, imageAsset.imageData);
      iconSize = imageAsset.size;
      iconColor = imageAsset.color;
      iconMode = imageAsset.mode;
      iconGradient = imageAsset.gradient;
    } else if (customIconBytes != null) {
      // Custom icon bytes
      imageData = customIconBytes;
      imageFormat = 'png'; // IconData is rendered as PNG
      iconSize = widget.config.customIconSize ?? 20.0;
      iconColor = widget.icon?.color;
      iconMode = widget.icon?.mode;
      iconGradient = widget.icon?.gradient;
      paletteColors = widget.icon?.paletteColors;
    } else if (widget.icon != null) {
      // SF Symbol
      iconName = widget.icon!.name;
      iconSize = widget.icon!.size;
      iconColor = widget.icon!.color;
      iconMode = widget.icon!.mode;
      iconGradient = widget.icon!.gradient;
      paletteColors = widget.icon!.paletteColors;
    }

    // Calculate padding for icon buttons when not provided
    // Apple HIG specifies minimum touch target of 44×44 points
    const double kMinimumTouchTarget = 44.0;
    final isIconButton = widget.isIcon && widget.label == null;
    EdgeInsets? effectivePadding = widget.config.padding;
    if (isIconButton &&
        effectivePadding == null &&
        widget.config.width == null &&
        widget.config.minHeight == null) {
      // Calculate padding to make button circular: iconSize * 0.5 on each side
      // Ensure minimum size of 44 points per Apple HIG
      final calculatedSize = iconSize + (iconSize * 0.5) * 2;
      final finalSize = calculatedSize.clamp(
        kMinimumTouchTarget,
        double.infinity,
      );
      // Adjust padding to maintain circular shape while respecting minimum size
      final calculatedPadding = (finalSize - iconSize) / 2;
      effectivePadding = EdgeInsets.all(calculatedPadding);
    }

    final creationParams = <String, dynamic>{
      if (widget.label != null) 'buttonTitle': widget.label,
      if (widget.semanticLabel != null) 'semanticLabel': widget.semanticLabel,
      if (customIconBytes != null) 'buttonCustomIconBytes': customIconBytes,
      if (imageAsset != null) ...{
        if (assetPath != null) 'buttonAssetPath': assetPath,
        if (imageData != null) 'buttonImageData': imageData,
        if (imageFormat != null) 'buttonImageFormat': imageFormat,
      },
      if (iconName.isNotEmpty) 'buttonIconName': iconName,
      'buttonIconSize': iconSize,
      if (iconColor != null)
        'buttonIconColor': resolveColorToArgb(iconColor, context),
      if (iconMode != null) 'buttonIconRenderingMode': iconMode.name,
      if (paletteColors != null)
        'buttonIconPaletteColors': paletteColors
            .map((c) => resolveColorToArgb(c, context))
            .toList(),
      if (iconGradient != null) 'buttonIconGradientEnabled': iconGradient,
      if (iconName.isNotEmpty && widget.icon?.weight != null)
        'buttonIconWeight': widget.icon!.weight!.name,
      'round': true, // Always round
      'buttonStyle': widget.config.style.name,
      'enabled': (widget.enabled && widget.onPressed != null),
      'isDark': _isDark,
      if (widget.config.appearance != CNGlassAppearance.adaptive)
        'appearance': widget.config.appearance.name,
      'style': encodeStyle(context, tint: _effectiveTint),
      'imagePlacement': widget.config.imagePlacement.name,
      if (widget.config.imagePadding != null)
        'imagePadding': widget.config.imagePadding,
      if (effectivePadding != null) ...{
        if (effectivePadding.top != 0.0) 'paddingTop': effectivePadding.top,
        if (effectivePadding.bottom != 0.0)
          'paddingBottom': effectivePadding.bottom,
        if (effectivePadding.left != 0.0) 'paddingLeft': effectivePadding.left,
        if (effectivePadding.right != 0.0)
          'paddingRight': effectivePadding.right,
        // Support horizontal/vertical as convenience
        if (effectivePadding.left == effectivePadding.right &&
            effectivePadding.left != 0.0)
          'paddingHorizontal': effectivePadding.left,
        if (effectivePadding.top == effectivePadding.bottom &&
            effectivePadding.top != 0.0)
          'paddingVertical': effectivePadding.top,
      },
      if (widget.config.contentPadding case final p?)
        'contentInsets': [p.top, p.start, p.bottom, p.end],
      if (widget.config.borderRadius != null)
        'borderRadius': widget.config.borderRadius,
      if (widget.config.minHeight != null) 'minHeight': widget.config.minHeight,
      if (widget.config.glassEffectUnionId != null)
        'glassEffectUnionId': widget.config.glassEffectUnionId,
      if (widget.config.glassEffectId != null)
        'glassEffectId': widget.config.glassEffectId,
      'glassEffectInteractive': widget.config.glassEffectInteractive,
      if (widget.badgeCount != null) 'badgeCount': widget.badgeCount,
      'interaction': widget.config.interaction,
      if (widget.config.labelFontFamily != null)
        'labelFontFamily': widget.config.labelFontFamily,
      if (widget.config.labelFontSize != null)
        'labelFontSize': widget.config.labelFontSize,
      if (widget.config.labelColor != null)
        'labelColor': resolveColorToArgb(widget.config.labelColor!, context),
      if (widget.config.labelColorLight != null)
        'labelColorLight': resolveColorToArgb(
          widget.config.labelColorLight!,
          context,
        ),
      if (widget.config.labelColorDark != null)
        'labelColorDark': resolveColorToArgb(
          widget.config.labelColorDark!,
          context,
        ),
      if (widget.config.labelFontWeight != null)
        'labelFontWeight': widget.config.labelFontWeight!.value,
    };

    // Issue #53 fix: when a modal is presented above our host route, destroy
    // the native button's PlatformView so it's removed from the shared iOS
    // PlatformView container. Otherwise hybrid-composition z-order desyncs
    // with the sheet's own PlatformViews during drag → visual bleed.
    // The existing `setTransitioning` clipping (Issue #29) is unrelated and
    // remains in place for route-transition halo containment.
    //
    // The placeholder dimensions MUST match the live build's
    // `SizedBox(height, width, child: platformView)` formula exactly,
    // otherwise surrounding layout reflows during hide/show. The live
    // formula depends on LayoutBuilder constraints, so the
    // maybeHiddenPlaceholder check has to live INSIDE the LayoutBuilder.

    return wrapWithModalInteractionGuard(
      LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedWidth = constraints.hasBoundedWidth;
          final preferIntrinsic = widget.config.shrinkWrap || !hasBoundedWidth;
          double? width;
          // For icon-only buttons, use fixed width/height
          // For buttons with label (with or without icon), use intrinsic width
          final isIconButton = widget.isIcon && widget.label == null;

          // Calculate circular dimensions for icon buttons when padding/width/minHeight not provided
          // Apple HIG specifies minimum touch target of 44×44 points
          const double kMinimumTouchTarget = 44.0;
          double? calculatedSize;
          if (isIconButton &&
              widget.config.padding == null &&
              widget.config.width == null &&
              widget.config.minHeight == null) {
            // Get icon size
            double iconSize = 20.0;
            if (imageAsset != null) {
              iconSize = imageAsset.size;
            } else if (widget.icon != null) {
              iconSize = widget.icon!.size;
            } else if (widget.customIcon != null) {
              iconSize = widget.config.customIconSize ?? 20.0;
            }
            // Calculate circular size: icon size + padding on all sides
            // Use a padding of iconSize * 0.5 on each side for a nice circular appearance
            // Ensure minimum size of 44 points per Apple HIG
            calculatedSize = (iconSize + (iconSize * 0.5) * 2).clamp(
              kMinimumTouchTarget,
              double.infinity,
            );
          }

          final defaultHeight =
              widget.config.minHeight ?? calculatedSize ?? 44.0;
          // A button with a label takes the size measured for it, else the
          // last one measured, else a placeholder until the first
          // measurement; it is created hidden then, and shown in the frame
          // that gives it its size (#154).
          final measured = _measuredSize(widget.label);
          final sizedToLabel = !isIconButton && preferIntrinsic;
          if (isIconButton) {
            width = widget.config.width ?? calculatedSize ?? defaultHeight;
          } else if (sizedToLabel) {
            width = measured?.width ?? _intrinsicWidth ?? 80.0;
          }
          final double height;
          if (widget.label != null) {
            height = _labelButtonHeight(measured?.height ?? _intrinsicHeight);
          } else {
            // Use intrinsic height when image is top/bottom to prevent cropping
            height = (_imageAboveOrBelow && _intrinsicHeight != null)
                ? _intrinsicHeight!
                : defaultHeight;
          }
          final hasSize =
              measured != null ||
              _intrinsicWidth != null ||
              _intrinsicHeight != null;
          final hiddenUntilSized =
              widget.label != null &&
              measured == null &&
              (sizedToLabel || _heightFollowsContent);
          final animate =
              widget.config.animateSizeChanges && _laidOutMeasured && hasSize;
          _sizedToLabel = sizedToLabel;
          _laidOutWidth = width;
          _laidOutHeight = height;
          _laidOutMeasured = hasSize;
          final params = {
            ...creationParams,
            if (hiddenUntilSized) 'hiddenUntilSized': true,
            if (widget.config.animateSizeChanges && sizedToLabel)
              'keepsTitleWhole': true,
          };

          // Modal-hide placeholder: dimensions MUST mirror the live
          // SizedBox(height: height, width: width, child: platformView) below.
          // If width is null the live build stretches to bounded constraints,
          // so do the same here (use constraints.maxWidth when bounded).
          final placeholderWidth =
              width ??
              (constraints.hasBoundedWidth ? constraints.maxWidth : null);
          final hidden = maybeHiddenPlaceholder(
            height: height,
            width: placeholderWidth,
          );
          if (hidden != null) return hidden;

          final platformView = CNSliceBridge(
            child: defaultTargetPlatform == TargetPlatform.iOS
                ? UiKitView(
                    viewType: viewType,
                    creationParams: params,
                    creationParamsCodec: const StandardMessageCodec(),
                    onPlatformViewCreated: _onCreated,
                    gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                      // Forward taps to native; let Flutter keep drags for scrolling.
                      Factory<TapGestureRecognizer>(
                        () => TapGestureRecognizer(),
                      ),
                    },
                  )
                : AppKitView(
                    viewType: viewType,
                    creationParams: params,
                    creationParamsCodec: const StandardMessageCodec(),
                    onPlatformViewCreated: _onCreated,
                    gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                      Factory<TapGestureRecognizer>(
                        () => TapGestureRecognizer(),
                      ),
                    },
                  ),
          );

          final buttonWidget = Listener(
            onPointerDown: (e) {
              if (!widget.config.interaction) return;
              _downPosition = e.position;
              _setPressed(true);
            },
            onPointerMove: (e) {
              if (!widget.config.interaction) return;
              final start = _downPosition;
              if (start != null && _pressed) {
                final moved = (e.position - start).distance;
                if (moved > kTouchSlop) {
                  _setPressed(false);
                }
              }
            },
            onPointerUp: (_) {
              if (!widget.config.interaction) return;
              _setPressed(false);
              _downPosition = null;
            },
            onPointerCancel: (_) {
              if (!widget.config.interaction) return;
              _setPressed(false);
              _downPosition = null;
            },
            // Always an AnimatedContainer, so turning the animation on or off
            // keeps the native view. No ClipRect around it: one the size of
            // the view clips nothing in Flutter, but under a scaled page the
            // engine masks the native view to its bounds, which cuts the
            // glass's glow into a box (#156).
            child: AnimatedContainer(
              duration: animate
                  ? widget.config.sizeAnimationDuration
                  : Duration.zero,
              curve: widget.config.sizeAnimationCurve,
              height: height,
              width: width,
              child: platformView,
            ),
          );

          // Ignores pointers while interaction is off. Always present, so
          // turning interaction off or on keeps the native view (the native
          // side gets `setInteraction`) instead of creating a new one.
          return IgnorePointer(
            ignoring: !widget.config.interaction,
            child: buttonWidget,
          );
        },
      ),
    );
  }

  void _onCreated(int id) {
    final ch = MethodChannel('CupertinoNativeButton_$id');
    _channel = ch;
    ch.setMethodCallHandler(_onMethodCall);
    resetHaloContainment();
    // Clear previous intrinsic dimensions when view is recreated
    _intrinsicWidth = null;
    _intrinsicHeight = null;
    _lastTint = resolveColorToArgb(_effectiveTint, context);
    _lastIsDark = _isDark;
    _lastAppearance = widget.config.appearance;
    _lastTitle = widget.label;
    _lastIconName = widget.icon?.name;
    _lastIconSize = widget.icon?.size;
    _lastIconWeight = widget.icon?.weight;
    _lastIconColor = resolveColorToArgb(widget.icon?.color, context);
    _lastStyle = widget.config.style;
    _lastImagePlacement = widget.config.imagePlacement;
    _lastImagePadding = widget.config.imagePadding;
    _lastPadding = widget.config.padding;
    _lastContentPadding = widget.config.contentPadding;
    _lastImageAssetPath = widget.imageAsset?.assetPath;
    _lastImageAssetData = widget.imageAsset?.imageData;
    _lastCustomIcon = widget.customIcon;
    _lastCustomIconLook = _customIconLook;
    _lastBadgeCount = widget.badgeCount;
    _lastInteraction = widget.config.interaction;
    _lastSemanticLabel = widget.semanticLabel;
    _lastLabelFontFamily = widget.config.labelFontFamily;
    _lastLabelFontSize = widget.config.labelFontSize;
    _lastLabelColor = widget.config.labelColor != null
        ? resolveColorToArgb(widget.config.labelColor!, context)
        : null;
    _lastLabelColorLight = resolveColorToArgb(
      widget.config.labelColorLight,
      context,
    );
    _lastLabelColorDark = resolveColorToArgb(
      widget.config.labelColorDark,
      context,
    );
    _lastLabelFontWeight = widget.config.labelFontWeight?.value;
    // Measure the button; one created hidden is shown in the frame that
    // gives it the measured size.
    _requestIntrinsicSize(reveal: widget.label != null);
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'pressed':
        if (widget.enabled &&
            widget.config.interaction &&
            widget.onPressed != null) {
          widget.onPressed!();
        }
        break;
    }
    return null;
  }

  /// Measures the native button and lays out its size. With [reveal], also
  /// shows a button created hidden, in the frame that gives it that size.
  Future<void> _requestIntrinsicSize({bool reveal = false}) async {
    final ch = _channel;
    // Called after awaits; a button disposed meanwhile has no context to
    // build the size key from (#245).
    if (ch == null || !mounted) return;
    final label = widget.label;
    final key = _sizeKey(label);
    Size? size;
    try {
      size = _sizeFrom(await ch.invokeMethod<Map>('getIntrinsicSize'));
    } catch (_) {}
    if (!mounted || !identical(ch, _channel)) return;
    if (size != null && label != null && label == widget.label) {
      _rememberSize(key, size);
    }
    if (reveal) {
      ch
          .invokeMethod<void>('reveal', size == null ? null : _sizeArgs(size))
          .catchError((Object _) {});
    }
    if (size != null &&
        (size.width != _intrinsicWidth || size.height != _intrinsicHeight)) {
      final measured = size;
      setState(() {
        _intrinsicWidth = measured.width;
        _intrinsicHeight = measured.height;
      });
    }
  }

  static Size? _sizeFrom(Map? map) {
    final w = (map?['width'] as num?)?.toDouble();
    final h = (map?['height'] as num?)?.toDouble();
    return w == null || h == null ? null : Size(w, h);
  }

  /// Sets a new label. A button sized to its label is measured with it
  /// first, and the native side sets it in the layout pass that applies the
  /// new size, so the label is never drawn at the old width, truncated
  /// (#154). With `animateSizeChanges` it is set at once and kept whole
  /// while the size eases to the new one.
  Future<void> _setTitle(MethodChannel ch, String title) async {
    final keepWhole = widget.config.animateSizeChanges && _sizedToLabel;
    if (!_sizedToLabel && !_heightFollowsContent) {
      await ch.invokeMethod('setButtonTitle', {'title': title});
      if (mounted) _requestIntrinsicSize();
      return;
    }
    final key = _sizeKey(title);
    var size = _measuredSizes[key];
    if (size == null) {
      try {
        size = _sizeFrom(
          await ch.invokeMethod<Map>('measureTitle', {'title': title}),
        );
      } on MissingPluginException {
        size = null;
      }
      if (!mounted || !identical(ch, _channel)) return;
    }
    if (size == null) {
      await ch.invokeMethod('setButtonTitle', {'title': title});
      if (mounted) _requestIntrinsicSize();
      return;
    }
    _rememberSize(key, size);
    final applied = ch.invokeMethod('setButtonTitle', {
      'title': title,
      'keepsTitleWhole': keepWhole,
      if (!keepWhole) ..._sizeArgs(size),
    });
    final measured = size;
    if (measured.width != _intrinsicWidth ||
        measured.height != _intrinsicHeight) {
      setState(() {
        _intrinsicWidth = measured.width;
        _intrinsicHeight = measured.height;
      });
    }
    await applied;
  }

  Future<void> _syncPropsToNativeIfNeeded() async {
    final ch = _channel;
    if (ch == null) return;
    // Capture all context-derived values before any async operations
    final tint = resolveColorToArgb(_effectiveTint, context);
    final preIconName = widget.icon?.name;
    final preIconSize = widget.icon?.size;
    final preIconColor = resolveColorToArgb(widget.icon?.color, context);
    final preImageAssetColor = resolveColorToArgb(
      widget.imageAsset?.color,
      context,
    );
    final labelColorArgb = widget.config.labelColor != null
        ? resolveColorToArgb(widget.config.labelColor!, context)
        : null;
    final labelColorLight = resolveColorToArgb(
      widget.config.labelColorLight,
      context,
    );
    final labelColorDark = resolveColorToArgb(
      widget.config.labelColorDark,
      context,
    );
    final labelWeight = widget.config.labelFontWeight?.value;
    // Resolved here too: the icon is sent after several awaits, and the
    // button can be gone by then (#245).
    final prePaletteColors = widget.icon?.paletteColors
        ?.map((c) => resolveColorToArgb(c, context))
        .toList();

    if (_lastTint != tint) {
      // A tint set back to null resets the native one.
      await ch.invokeMethod(
        'setStyle',
        tint != null ? {'tint': tint} : {'clearTint': true},
      );
      _lastTint = tint;
    }
    if (_lastStyle != widget.config.style) {
      await ch.invokeMethod('setStyle', {
        'buttonStyle': widget.config.style.name,
      });
      _lastStyle = widget.config.style;
      // Styles have different insets.
      _requestIntrinsicSize();
    }
    // Enabled state
    await ch.invokeMethod('setEnabled', {
      'enabled': (widget.enabled && widget.onPressed != null),
    });
    if (_lastTitle != widget.label && widget.label != null) {
      _lastTitle = widget.label;
      await _setTitle(ch, widget.label!);
      if (!mounted) return;
    }

    // Sync imagePlacement
    if (_lastImagePlacement != widget.config.imagePlacement) {
      await ch.invokeMethod('setImagePlacement', {
        'placement': widget.config.imagePlacement.name,
      });
      _lastImagePlacement = widget.config.imagePlacement;
      // Request intrinsic size when placement changes (affects layout)
      _requestIntrinsicSize();
    }

    // Sync imagePadding
    if (_lastImagePadding != widget.config.imagePadding) {
      if (widget.config.imagePadding != null) {
        await ch.invokeMethod('setImagePadding', {
          'padding': widget.config.imagePadding,
        });
      } else {
        await ch.invokeMethod('setImagePadding', null);
      }
      _lastImagePadding = widget.config.imagePadding;
      // Request intrinsic size when padding changes (affects layout)
      _requestIntrinsicSize();
    }

    // Exact insets (#169), set in place.
    if (_lastContentPadding != widget.config.contentPadding) {
      final p = widget.config.contentPadding;
      _lastContentPadding = p;
      await ch.invokeOptionalMethod('setContentInsets', {
        'insets': p == null ? null : [p.top, p.start, p.bottom, p.end],
      });
      _requestIntrinsicSize();
    }

    // Sync padding
    if (_lastPadding != widget.config.padding) {
      // Padding is handled via creationParams, so we need to rebuild the view
      // This is a limitation - in a production app, you might want to handle this differently
      _requestIntrinsicSize();
      _lastPadding = widget.config.padding;
    }

    // Sync label style (Issue #40): font family / size / color / weight.
    if (_lastLabelFontFamily != widget.config.labelFontFamily ||
        _lastLabelFontSize != widget.config.labelFontSize ||
        _lastLabelColor != labelColorArgb ||
        _lastLabelColorLight != labelColorLight ||
        _lastLabelColorDark != labelColorDark ||
        _lastLabelFontWeight != labelWeight) {
      await ch.invokeOptionalMethod('setLabelStyle', {
        if (widget.config.labelFontFamily != null)
          'labelFontFamily': widget.config.labelFontFamily,
        if (widget.config.labelFontSize != null)
          'labelFontSize': widget.config.labelFontSize,
        if (labelColorArgb != null) 'labelColor': labelColorArgb,
        if (labelColorLight != null) 'labelColorLight': labelColorLight,
        if (labelColorDark != null) 'labelColorDark': labelColorDark,
        if (labelWeight != null) 'labelFontWeight': labelWeight,
        // Always include "clear" markers so native can reset removed values.
        'clearFontFamily': widget.config.labelFontFamily == null,
        'clearFontSize': widget.config.labelFontSize == null,
        'clearLabelColor': labelColorArgb == null,
        'clearLabelColorLight': labelColorLight == null,
        'clearLabelColorDark': labelColorDark == null,
        'clearFontWeight': labelWeight == null,
      });
      _lastLabelFontFamily = widget.config.labelFontFamily;
      _lastLabelFontSize = widget.config.labelFontSize;
      _lastLabelColor = labelColorArgb;
      _lastLabelColorLight = labelColorLight;
      _lastLabelColorDark = labelColorDark;
      _lastLabelFontWeight = labelWeight;
      _requestIntrinsicSize();
    }

    // Sync icon properties if icon is present (works for both icon-only and label+icon buttons)
    if (widget.icon != null ||
        widget.imageAsset != null ||
        widget.customIcon != null) {
      final iconName = preIconName;
      final iconSize = preIconSize;
      final iconColor = preIconColor;
      final updates = <String, dynamic>{};

      // Check if imageAsset path or data changed
      final imageAssetPathChanged =
          _lastImageAssetPath != widget.imageAsset?.assetPath;
      final imageAssetDataChanged =
          _lastImageAssetData != widget.imageAsset?.imageData;
      final customIconChanged =
          _lastCustomIcon != widget.customIcon ||
          _lastCustomIconLook != _customIconLook;

      // Check if we switched from one icon type to another
      final hadImageAsset = _lastImageAssetPath != null;
      final hasImageAsset = widget.imageAsset != null;
      final hadCustomIcon = _lastCustomIcon != null;
      final hasCustomIcon = widget.customIcon != null;
      final iconTypeChanged =
          (hadImageAsset != hasImageAsset) || (hadCustomIcon != hasCustomIcon);

      // Handle imageAsset (takes precedence over SF Symbol)
      if (widget.imageAsset != null) {
        // Update if path/data changed OR if we switched from another icon type
        if (imageAssetPathChanged || imageAssetDataChanged || iconTypeChanged) {
          // Resolve asset path based on device pixel ratio
          final resolvedAssetPath = await resolveAssetPathForPixelRatio(
            widget.imageAsset!.assetPath,
          );
          if (!mounted) return;

          updates['buttonAssetPath'] = resolvedAssetPath;
          updates['buttonImageData'] = widget.imageAsset!.imageData;
          // Auto-detect format if not provided (use resolved path)
          updates['buttonImageFormat'] =
              widget.imageAsset!.imageFormat ??
              detectImageFormat(
                resolvedAssetPath,
                widget.imageAsset!.imageData,
              );
          updates['buttonIconSize'] = widget.imageAsset!.size;
          if (widget.imageAsset!.color != null) {
            if (mounted) {
              updates['buttonIconColor'] = resolveColorToArgb(
                widget.imageAsset!.color,
                context,
              );
            }
          }
          if (widget.imageAsset!.mode != null) {
            updates['buttonIconRenderingMode'] = widget.imageAsset!.mode!.name;
          }
          if (widget.imageAsset!.gradient != null) {
            updates['buttonIconGradientEnabled'] = widget.imageAsset!.gradient;
          }
          // Update tracking variables
          _lastImageAssetPath = widget.imageAsset!.assetPath;
          _lastImageAssetData = widget.imageAsset!.imageData;
          _lastCustomIcon = null; // Clear custom icon tracking
        } else {
          // Even if path didn't change, check if other imageAsset properties changed
          final sizeChanged = _lastIconSize != widget.imageAsset!.size;
          final colorChanged = _lastIconColor != preImageAssetColor;

          if (sizeChanged || colorChanged) {
            updates['buttonIconSize'] = widget.imageAsset!.size;
            if (widget.imageAsset!.color != null &&
                preImageAssetColor != null) {
              updates['buttonIconColor'] = preImageAssetColor;
            }
            if (widget.imageAsset!.mode != null) {
              updates['buttonIconRenderingMode'] =
                  widget.imageAsset!.mode!.name;
            }
            if (widget.imageAsset!.gradient != null) {
              updates['buttonIconGradientEnabled'] =
                  widget.imageAsset!.gradient;
            }
            // Always include asset path when updating other properties
            final resolvedAssetPath = await resolveAssetPathForPixelRatio(
              widget.imageAsset!.assetPath,
            );
            if (!mounted) return;

            updates['buttonAssetPath'] = resolvedAssetPath;
            updates['buttonImageData'] = widget.imageAsset!.imageData;
            updates['buttonImageFormat'] =
                widget.imageAsset!.imageFormat ??
                detectImageFormat(
                  resolvedAssetPath,
                  widget.imageAsset!.imageData,
                );
          }
        }
      } else if (widget.customIcon != null) {
        // Handle custom icon - update if changed OR if we switched from another icon type
        if (customIconChanged || iconTypeChanged) {
          // Handle custom icon change - need to render it first
          final customIconSize = widget.config.customIconSize ?? 20.0;
          final customIconBytes = await iconDataToImageBytes(
            widget.customIcon!,
            size: customIconSize,
            fit: widget.config.customIconFit,
          );
          if (customIconBytes != null) {
            updates['buttonCustomIconBytes'] = customIconBytes;
            updates['buttonIconSize'] = customIconSize;
            if (widget.icon?.color != null) {
              if (mounted) {
                updates['buttonIconColor'] = resolveColorToArgb(
                  widget.icon!.color,
                  context,
                );
              }
            }
            if (widget.icon?.mode != null) {
              updates['buttonIconRenderingMode'] = widget.icon!.mode!.name;
            }
            if (widget.icon?.paletteColors != null) {
              updates['buttonIconPaletteColors'] = prePaletteColors;
            }
            if (widget.icon?.gradient != null) {
              updates['buttonIconGradientEnabled'] = widget.icon!.gradient;
            }
            _lastCustomIcon = widget.customIcon;
            _lastCustomIconLook = _customIconLook;
            _lastImageAssetPath = null; // Clear imageAsset tracking
            _lastImageAssetData = null;
          }
        }
      } else {
        // Fallback to SF Symbol
        // Check if any SF Symbol properties changed OR if we switched from another icon type
        bool hasChanges = false;

        if (_lastIconName != iconName && iconName != null) {
          hasChanges = true;
          _lastIconName = iconName;
        }
        if (_lastIconSize != iconSize && iconSize != null) {
          hasChanges = true;
          _lastIconSize = iconSize;
        }
        if (_lastIconColor != iconColor && iconColor != null) {
          hasChanges = true;
          _lastIconColor = iconColor;
        }
        if (_lastIconWeight != widget.icon?.weight) {
          hasChanges = true;
          _lastIconWeight = widget.icon?.weight;
        }

        // If any property changed OR icon type changed, include the icon source
        if ((hasChanges || iconTypeChanged) && iconName != null) {
          updates['buttonIconName'] = iconName;
          // An empty name goes back to the system's weight.
          updates['buttonIconWeight'] = widget.icon?.weight?.name ?? '';
          if (iconSize != null) {
            updates['buttonIconSize'] = iconSize;
          }
          if (iconColor != null) {
            updates['buttonIconColor'] = iconColor;
          }
          if (widget.icon?.mode != null) {
            updates['buttonIconRenderingMode'] = widget.icon!.mode!.name;
          }
          if (widget.icon?.paletteColors != null) {
            updates['buttonIconPaletteColors'] = prePaletteColors;
          }
          if (widget.icon?.gradient != null) {
            updates['buttonIconGradientEnabled'] = widget.icon!.gradient;
          }
          // Clear imageAsset and customIcon tracking when using SF Symbol
          if (iconTypeChanged) {
            _lastImageAssetPath = null;
            _lastImageAssetData = null;
            _lastCustomIcon = null;
          }
        }
      }

      if (updates.isNotEmpty) {
        await ch.invokeMethod('setButtonIcon', updates);
        if (!mounted) return;
        // Request intrinsic size when icon changes (affects layout)
        _requestIntrinsicSize();
      }
    }

    // Sync badge count
    if (_lastBadgeCount != widget.badgeCount) {
      await ch.invokeMethod('setBadgeCount', {'badgeCount': widget.badgeCount});
      _lastBadgeCount = widget.badgeCount;
    }

    // Sync interaction state
    if (_lastInteraction != widget.config.interaction) {
      await ch.invokeOptionalMethod('setInteraction', {
        'interaction': widget.config.interaction,
      });
      _lastInteraction = widget.config.interaction;
    }

    // Sync the VoiceOver label
    if (_lastSemanticLabel != widget.semanticLabel) {
      await ch.invokeOptionalMethod('setSemanticLabel', {
        'label': widget.semanticLabel,
      });
      _lastSemanticLabel = widget.semanticLabel;
    }
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final ch = _channel;
    if (ch == null) return;
    // Capture context-derived values before any awaits
    final isDark = _isDark;
    final appearance = widget.config.appearance;
    final tint = resolveColorToArgb(_effectiveTint, context);
    if (_lastIsDark != isDark || _lastAppearance != appearance) {
      _lastIsDark = isDark;
      _lastAppearance = appearance;
      await ch.invokeMethod('setBrightness', {
        'isDark': isDark,
        'appearance': appearance.name,
      });
    }
    // Also propagate theme-driven tint changes (e.g., accent color changes)
    if (_lastTint != tint) {
      // A tint set back to null resets the native one.
      await ch.invokeMethod(
        'setStyle',
        tint != null ? {'tint': tint} : {'clearTint': true},
      );
      _lastTint = tint;
    }
  }

  Future<void> _setPressed(bool pressed) async {
    final ch = _channel;
    if (ch == null) return;
    if (_pressed == pressed) return;
    _pressed = pressed;
    try {
      await ch.invokeMethod('setPressed', {'pressed': pressed});
    } catch (_) {}
  }

  Widget _buildCupertinoFallback(BuildContext context) {
    // For iOS < 26, use CupertinoButton with appropriate styling
    Widget? iconWidget;
    if (widget.imageAsset != null) {
      // Use CNIcon to properly render the image asset
      iconWidget = CNIcon(
        imageAsset: widget.imageAsset,
        size: widget.imageAsset!.size,
      );
    } else if (widget.customIcon != null) {
      iconWidget = Icon(
        widget.customIcon,
        size: widget.config.customIconSize ?? 20.0,
      );
    } else if (widget.icon != null) {
      // Use CNIcon to properly render SF Symbols (instead of placeholder)
      iconWidget = CNIcon(
        symbol: widget.icon,
        size: widget.icon!.size,
        color: widget.icon!.color,
      );
    }

    Widget child;
    // Check for icon-only button (has icon but no label)
    final isIconOnlyButton = widget.isIcon && widget.label == null;
    if (isIconOnlyButton) {
      child = iconWidget ?? const SizedBox.shrink();
    } else {
      if (iconWidget != null && widget.label != null) {
        // Handle image placement
        switch (widget.config.imagePlacement) {
          case CNImagePlacement.leading:
            child = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                if (widget.config.imagePadding != null)
                  SizedBox(width: widget.config.imagePadding!),
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
              ],
            );
            break;
          case CNImagePlacement.trailing:
            child = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
                if (widget.config.imagePadding != null)
                  SizedBox(width: widget.config.imagePadding!),
                iconWidget,
              ],
            );
            break;
          case CNImagePlacement.top:
            child = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                if (widget.config.imagePadding != null)
                  SizedBox(height: widget.config.imagePadding!),
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
              ],
            );
            break;
          case CNImagePlacement.bottom:
            child = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
                if (widget.config.imagePadding != null)
                  SizedBox(height: widget.config.imagePadding!),
                iconWidget,
              ],
            );
            break;
        }
      } else {
        child = Text(
          widget.label ?? '',
          maxLines: widget.config.maxLines,
          overflow: widget.config.maxLines != null
              ? TextOverflow.ellipsis
              : null,
        );
      }
    }

    // Calculate circular dimensions for icon buttons when padding/width/minHeight not provided
    // Apple HIG specifies minimum touch target of 44×44 points
    const double kMinimumTouchTarget = 44.0;
    double? calculatedSize;
    EdgeInsets? effectivePadding = widget.config.padding;
    if (widget.isIcon &&
        widget.label == null &&
        effectivePadding == null &&
        widget.config.width == null &&
        widget.config.minHeight == null) {
      // Get icon size
      double iconSize = 20.0;
      if (widget.imageAsset != null) {
        iconSize = widget.imageAsset!.size;
      } else if (widget.icon != null) {
        iconSize = widget.icon!.size;
      } else if (widget.customIcon != null) {
        iconSize = widget.config.customIconSize ?? 20.0;
      }
      // Calculate circular size: icon size + padding on all sides
      // Ensure minimum size of 44 points per Apple HIG
      final calculatedSizeValue = iconSize + (iconSize * 0.5) * 2;
      calculatedSize = calculatedSizeValue.clamp(
        kMinimumTouchTarget,
        double.infinity,
      );
      // Adjust padding to maintain circular shape while respecting minimum size
      final calculatedPadding = (calculatedSize - iconSize) / 2;
      effectivePadding = EdgeInsets.all(calculatedPadding);
    }

    final defaultHeight = widget.config.minHeight ?? calculatedSize ?? 44.0;
    final buttonWidth = widget.isIcon
        ? (widget.config.width ?? calculatedSize ?? defaultHeight)
        : null;
    final buttonPadding = widget.isIcon
        ? (effectivePadding ?? const EdgeInsets.all(8))
        : (widget.config.padding ??
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8));
    final borderRadius = widget.config.borderRadius ?? defaultHeight / 2;

    final button = SizedBox(
      height: defaultHeight,
      width: buttonWidth,
      child: CupertinoButton(
        // ignore: deprecated_member_use
        minSize:
            0, // Disable built-in minimum size to prevent conflicts with SizedBox
        padding: buttonPadding,
        borderRadius: BorderRadius.circular(borderRadius),
        pressedOpacity: 0.4, // Explicit press feedback
        color: _getCupertinoButtonColor(context),
        onPressed:
            (widget.enabled &&
                widget.config.interaction &&
                widget.onPressed != null)
            ? widget.onPressed
            : null,
        child: child,
      ),
    );

    // Wrap in IgnorePointer when interaction is disabled
    Widget result = button;
    if (!widget.config.interaction) {
      result = IgnorePointer(ignoring: true, child: button);
    }
    if (widget.semanticLabel != null) {
      result = Semantics(
        label: widget.semanticLabel,
        button: true,
        excludeSemantics: true,
        child: result,
      );
    }

    // Add badge if badgeCount is provided
    if (widget.badgeCount != null && widget.badgeCount! > 0) {
      return Stack(
        clipBehavior: Clip.none,
        children: [result, _buildBadge(widget.badgeCount!)],
      );
    }

    return result;
  }

  Widget _buildMaterialFallback(BuildContext context) {
    // For non-iOS/macOS, use Material design buttons
    Widget? iconWidget;
    if (widget.imageAsset != null) {
      // Use CNIcon for proper rendering
      iconWidget = CNIcon(
        imageAsset: widget.imageAsset,
        size: widget.imageAsset!.size,
      );
    } else if (widget.customIcon != null) {
      iconWidget = Icon(
        widget.customIcon,
        size: widget.config.customIconSize ?? 20.0,
      );
    } else if (widget.icon != null) {
      // Use CNIcon for SF Symbols
      iconWidget = CNIcon(
        symbol: widget.icon,
        size: widget.icon!.size,
        color: widget.icon!.color,
      );
    }

    Widget child;
    // Check for icon-only button (has icon but no label)
    final isIconOnlyButton = widget.isIcon && widget.label == null;
    if (isIconOnlyButton) {
      child = iconWidget ?? const SizedBox.shrink();
    } else {
      if (iconWidget != null && widget.label != null) {
        switch (widget.config.imagePlacement) {
          case CNImagePlacement.leading:
            child = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                if (widget.config.imagePadding != null)
                  SizedBox(width: widget.config.imagePadding!),
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
              ],
            );
            break;
          case CNImagePlacement.trailing:
            child = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
                if (widget.config.imagePadding != null)
                  SizedBox(width: widget.config.imagePadding!),
                iconWidget,
              ],
            );
            break;
          case CNImagePlacement.top:
            child = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                if (widget.config.imagePadding != null)
                  SizedBox(height: widget.config.imagePadding!),
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
              ],
            );
            break;
          case CNImagePlacement.bottom:
            child = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label ?? '',
                  maxLines: widget.config.maxLines,
                  overflow: widget.config.maxLines != null
                      ? TextOverflow.ellipsis
                      : null,
                ),
                if (widget.config.imagePadding != null)
                  SizedBox(height: widget.config.imagePadding!),
                iconWidget,
              ],
            );
            break;
        }
      } else {
        child = Text(
          widget.label ?? '',
          maxLines: widget.config.maxLines,
          overflow: widget.config.maxLines != null
              ? TextOverflow.ellipsis
              : null,
        );
      }
    }

    // Import material package - need to check if it's available
    // For now, use a simple Container with ElevatedButton-like appearance
    // Calculate circular dimensions for icon buttons when padding/width/minHeight not provided
    // Apple HIG specifies minimum touch target of 44×44 points
    const double kMinimumTouchTarget = 44.0;
    double? calculatedSize;
    EdgeInsets? effectivePadding = widget.config.padding;
    if (widget.isIcon &&
        widget.label == null &&
        effectivePadding == null &&
        widget.config.width == null &&
        widget.config.minHeight == null) {
      // Get icon size
      double iconSize = 20.0;
      if (widget.imageAsset != null) {
        iconSize = widget.imageAsset!.size;
      } else if (widget.icon != null) {
        iconSize = widget.icon!.size;
      } else if (widget.customIcon != null) {
        iconSize = widget.config.customIconSize ?? 20.0;
      }
      // Calculate circular size: icon size + padding on all sides
      // Ensure minimum size of 44 points per Apple HIG
      final calculatedSizeValue = iconSize + (iconSize * 0.5) * 2;
      calculatedSize = calculatedSizeValue.clamp(
        kMinimumTouchTarget,
        double.infinity,
      );
      // Adjust padding to maintain circular shape while respecting minimum size
      final calculatedPadding = (calculatedSize - iconSize) / 2;
      effectivePadding = EdgeInsets.all(calculatedPadding);
    }

    final defaultHeight = widget.config.minHeight ?? calculatedSize ?? 44.0;
    final button = SizedBox(
      height: defaultHeight,
      width: widget.isIcon
          ? (widget.config.width ?? calculatedSize ?? defaultHeight)
          : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap:
              (widget.enabled &&
                  widget.config.interaction &&
                  widget.onPressed != null)
              ? widget.onPressed
              : null,
          borderRadius: BorderRadius.circular(defaultHeight / 2),
          child: Container(
            padding: widget.isIcon
                ? (effectivePadding ?? const EdgeInsets.all(4))
                : (widget.config.padding ??
                      EdgeInsets.symmetric(horizontal: 12, vertical: 4)),
            decoration: BoxDecoration(
              color: _getMaterialButtonColor(context),
              borderRadius: BorderRadius.circular(defaultHeight / 2),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );

    // Wrap in IgnorePointer when interaction is disabled
    Widget result = button;
    if (!widget.config.interaction) {
      result = IgnorePointer(ignoring: true, child: button);
    }
    if (widget.semanticLabel != null) {
      result = Semantics(
        label: widget.semanticLabel,
        button: true,
        excludeSemantics: true,
        child: result,
      );
    }

    // Add badge if badgeCount is provided
    if (widget.badgeCount != null && widget.badgeCount! > 0) {
      return Stack(
        clipBehavior: Clip.none,
        children: [result, _buildBadge(widget.badgeCount!)],
      );
    }

    return result;
  }

  Color? _getCupertinoButtonColor(BuildContext context) {
    switch (widget.config.style) {
      case CNButtonStyle.filled:
      case CNButtonStyle.borderedProminent:
      case CNButtonStyle.prominentGlass:
      case CNButtonStyle.prominentClearGlass:
        return _effectiveTint;
      case CNButtonStyle.glass:
      case CNButtonStyle.clearGlass:
        // For iOS < 26, approximate glass with tinted appearance.
        // `_effectiveTint` is null for glass so the native side can pick its
        // own foreground, but the pre-26 fallback still needs a colour — take
        // it from the Cupertino theme, not Material's, so a custom
        // `CupertinoThemeData.primaryColor` keeps working here.
        return (_effectiveTint ?? ThemeHelper.getPrimaryColor(context))
            .withValues(alpha: 0.1);
      default:
        return null;
    }
  }

  Color? _getMaterialButtonColor(BuildContext context) {
    // Flutter's Material theme; under an app built on material_ui or
    // cupertino_ui, the primary color of that app's theme (#211).
    final primary = usesCupertinoUiTheme(context)
        ? ThemeHelper.getPrimaryColor(context)
        : Theme.of(context).primaryColor;
    switch (widget.config.style) {
      case CNButtonStyle.filled:
      case CNButtonStyle.borderedProminent:
      case CNButtonStyle.prominentGlass:
      case CNButtonStyle.prominentClearGlass:
        return _effectiveTint ?? primary;
      case CNButtonStyle.glass:
      case CNButtonStyle.clearGlass:
        return primary.withValues(alpha: 0.1);
      default:
        return Colors.transparent;
    }
  }

  Widget _buildBadge(int count) {
    // Format badge text (show "99+" for counts > 99)
    final badgeText = count > 99 ? '99+' : count.toString();

    return Positioned(
      top: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: CupertinoColors.systemRed,
          borderRadius: BorderRadius.circular(10),
        ),
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        child: Center(
          child: Text(
            badgeText,
            style: const TextStyle(
              color: CupertinoColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
