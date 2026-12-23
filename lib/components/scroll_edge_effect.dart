/// The iOS 26 scroll edge effect over Flutter content.
///
/// {@category Components}
library;

import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart'
    show CupertinoColors, CupertinoDynamicColor, CupertinoTheme;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../utils/cupertino_ui_bridge.dart';
import '../utils/slice_bridge.dart';
import '../utils/theme_helper.dart';
import '../utils/version_detector.dart';
import 'accessibility.dart';

/// The edge of the screen or scroll view a [CNScrollEdgeEffect] covers.
enum CNScrollEdge {
  /// The top edge, under the status bar or a bar at the top.
  top,

  /// The bottom edge, under the home indicator or a tab bar.
  bottom,
}

/// The look of a [CNScrollEdgeEffect], as `UIScrollEdgeEffect.Style`.
enum CNScrollEdgeStyle {
  /// The system's own style for the iOS version (`UIScrollEdgeEffect.Style`'s
  /// default, `.automatic`): soft on iOS 26, hard on iOS 27. UIKit picks it,
  /// as for a native scroll view.
  automatic,

  /// A soft, progressive blur that fades the content toward the
  /// [CNScrollEdgeEffect.backgroundColor] and out past the band.
  soft,

  /// An opaque band of the [CNScrollEdgeEffect.backgroundColor] that ends in
  /// a sharp line instead of fading out, for a bar whose content needs a
  /// clear separation from what scrolls under it.
  hard,
}

/// The system scroll edge effect of iOS 26 over the Flutter content behind
/// it: the progressive blur UIKit and SwiftUI apps get where content scrolls
/// under the status bar, a bar or the home indicator.
///
/// The effect is drawn by iOS itself (`UIScrollEdgeEffect`), so it matches
/// native apps and follows accessibility settings such as Reduce
/// Transparency. Under the band it blurs the content and fades it toward the
/// page's [backgroundColor], as under a navigation bar with a title, and it
/// is gone just past the band. Put it over the scrolling content, for
/// example in a [Stack]; it places itself at its [edge] and lets touches
/// through:
///
/// ```dart
/// Stack(
///   children: [
///     CustomScrollView(controller: controller, slivers: ...),
///     CNScrollEdgeEffect(edge: CNScrollEdge.top, controller: controller),
///   ],
/// )
/// ```
///
/// With a [controller] (or [scrollMetrics]), the effect shows while content
/// is scrolled under the edge and is gone at rest, as in a native scroll
/// view. iOS switches it on as soon as content is under the edge; it doesn't
/// fade in with the offset. Without either, it always shows.
///
/// [CNTabScaffold] can put one behind its tab bar
/// (`bottomScrollEdgeEffect: true`).
///
/// iOS 26 and later only. Elsewhere (earlier iOS, macOS, other platforms)
/// it draws nothing.
class CNScrollEdgeEffect extends StatefulWidget {
  /// Creates a scroll edge effect at [edge].
  const CNScrollEdgeEffect({
    super.key,
    this.edge = CNScrollEdge.top,
    this.height,
    this.reduceTransparencyHeight,
    this.style = CNScrollEdgeStyle.automatic,
    this.controller,
    this.scrollMetrics,
    this.brightness,
    this.backgroundColor,
    this.onAppearanceChanged,
    this.cornerRadius = 0,
  }) : assert(height == null || height >= 0),
       assert(cornerRadius >= 0),
       assert(
         reduceTransparencyHeight == null || reduceTransparencyHeight >= 0,
       ),
       assert(
         controller == null || scrollMetrics == null,
         'Pass a controller or scrollMetrics, not both',
       );

  /// The edge the effect covers. Defaults to [CNScrollEdge.top].
  final CNScrollEdge edge;

  /// The height of the band the effect covers, from the edge. The soft
  /// effect fades out at its end, as under a navigation bar.
  ///
  /// Defaults to the safe area on that edge (the status bar, or the home
  /// indicator), or 20 where there is none, which is what iOS covers in a
  /// scroll view without bars. Under a bar, pass the bar's height plus the
  /// safe area.
  final double? height;

  /// The height of the band while Reduce Transparency is on, in place of
  /// [height].
  ///
  /// With Reduce Transparency on, iOS draws the effect as an opaque band
  /// instead of a blur. A band that suits a soft blur behind a whole floating
  /// bar can then hide content that would show through the blur; a shorter
  /// band here, such as the home indicator area, keeps it visible. 0 draws no
  /// effect in that mode.
  ///
  /// The effect follows the setting by itself, also when it changes while
  /// the app runs. Null (the default) keeps [height] in both modes. The
  /// setting itself is [CNAccessibility.reduceTransparency].
  final double? reduceTransparencyHeight;

  /// The look of the effect. Defaults to [CNScrollEdgeStyle.automatic],
  /// which follows the system: soft on iOS 26, hard on iOS 27.
  final CNScrollEdgeStyle style;

  /// The scroll view's controller: the effect shows while its content is
  /// scrolled under the edge. Without it, the effect always shows.
  final ScrollController? controller;

  /// The scroll view's metrics, for a scroll view without a controller:
  /// update it from a `NotificationListener<ScrollMetricsNotification>` and
  /// `NotificationListener<ScrollUpdateNotification>` around the scroll
  /// view. The effect shows while its content is under the edge. Null
  /// metrics keep the effect on.
  final ValueListenable<ScrollMetrics?>? scrollMetrics;

  /// Whether the effect is drawn for light or dark content. Defaults to the
  /// app's brightness.
  final Brightness? brightness;

  /// The background colour of the content under the edge, as a native
  /// scroll view's background colour: the effect fades the content toward
  /// it, and the [CNScrollEdgeStyle.hard] band is this colour. Defaults to
  /// the [CupertinoTheme]'s scaffold background colour. A transparent colour
  /// leaves only the blur.
  final Color? backgroundColor;

  /// Called with the effect's light or dark appearance: once when the
  /// effect starts, then each time iOS switches it.
  ///
  /// Over dark content iOS draws the effect dark, and native content in the
  /// band, such as a navigation bar's title, switches to its dark
  /// appearance with it. Flutter content in the band, such as a title in a
  /// [Stack] over the effect, can't follow by itself; a [CupertinoDynamicColor]
  /// follows the app's brightness, not the band. Use this to give it the
  /// colour for the band's appearance:
  ///
  /// ```dart
  /// CNScrollEdgeEffect(
  ///   controller: controller,
  ///   onAppearanceChanged: (b) => setState(() => bandBrightness = b),
  /// )
  /// ```
  ///
  /// The starting appearance is [brightness] (the app's brightness by
  /// default). It is reported too, so content keeps up when the effect is
  /// created again, for example after it was removed while dark. A change of
  /// [brightness] switches the appearance as well, and is reported.
  ///
  /// iOS 26 darkens a soft band (the default `automatic` style there) over
  /// dark content. A `hard` band, and the opaque band shown with Reduce
  /// Transparency, is the page's colour, so it stays light on a light page.
  /// iOS 27 doesn't switch the band, not even a `soft` one, and keeps the
  /// status bar dark over it too. Only the native effect reports: the
  /// callback isn't called where the effect isn't drawn.
  final ValueChanged<Brightness>? onAppearanceChanged;

  /// The radius of the effect's two corners at its [edge], for a sheet or a
  /// card with rounded corners. Defaults to 0, square.
  ///
  /// The native view rounds itself, to the shape of a [ClipRRect] with this
  /// radius. A [ClipRRect] around the effect gives the same shape, but the
  /// engine then puts a mask over the native view, so clip the scrolling
  /// content only and put the effect outside that clip:
  ///
  /// ```dart
  /// Stack(
  ///   children: [
  ///     ClipRRect(
  ///       borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
  ///       child: ListView(controller: controller, children: rows),
  ///     ),
  ///     CNScrollEdgeEffect(cornerRadius: 12, controller: controller),
  ///   ],
  /// )
  /// ```
  final double cornerRadius;

  /// The extra height the view takes past [height], so the soft end of the
  /// effect isn't cut off.
  static const double _tail = 48;

  /// Whether the effect is drawn on this platform (iOS 26 and later).
  static bool get isSupported =>
      defaultTargetPlatform == TargetPlatform.iOS &&
      PlatformVersion.shouldUseNativeGlass;

  @override
  State<CNScrollEdgeEffect> createState() => _CNScrollEdgeEffectState();
}

class _CNScrollEdgeEffectState extends State<CNScrollEdgeEffect> {
  MethodChannel? _channel;
  double? _lastUnderneath;
  String? _lastStyle;
  double? _lastBand;
  double? _lastRtBand;
  bool? _lastDark;
  int? _lastColor;
  double? _lastCornerRadius;
  Brightness? _lastAppearance;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onScroll);
    widget.scrollMetrics?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(CNScrollEdgeEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.scrollMetrics != widget.scrollMetrics) {
      oldWidget.controller?.removeListener(_onScroll);
      oldWidget.scrollMetrics?.removeListener(_onScroll);
      widget.controller?.addListener(_onScroll);
      widget.scrollMetrics?.addListener(_onScroll);
      _onScroll();
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    widget.controller?.removeListener(_onScroll);
    widget.scrollMetrics?.removeListener(_onScroll);
    super.dispose();
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method != 'appearance') return null;
    final args = call.arguments;
    if (args is! Map || !mounted) return null;
    final appearance = args['isDark'] == true
        ? Brightness.dark
        : Brightness.light;
    if (appearance == _lastAppearance) return null;
    _lastAppearance = appearance;
    widget.onAppearanceChanged?.call(appearance);
    return null;
  }

  bool get _isDark => switch (widget.brightness) {
    Brightness.dark => true,
    Brightness.light => false,
    null => ThemeHelper.isDark(context),
  };

  /// [CNScrollEdgeEffect.backgroundColor], or the page's, as ARGB.
  int _color(BuildContext context) {
    final color = widget.backgroundColor;
    if (color != null) {
      final brightness = widget.brightness;
      final resolved = color is CupertinoDynamicColor && brightness != null
          ? (brightness == Brightness.dark ? color.darkColor : color.color)
          : resolveCupertinoColor(color, context);
      return resolved.toARGB32();
    }
    // The theme's colours are resolved for the app's brightness; for a
    // brightness of its own, the effect takes the system background.
    if (widget.brightness != null) {
      return (_isDark
              ? CupertinoColors.systemBackground.darkColor
              : CupertinoColors.systemBackground.color)
          .toARGB32();
    }
    return cupertinoThemeOf(context).scaffoldBackgroundColor.toARGB32();
  }

  double _band(BuildContext context) {
    final height = widget.height;
    if (height != null) return height;
    final padding = MediaQuery.paddingOf(context);
    final safe = widget.edge == CNScrollEdge.top ? padding.top : padding.bottom;
    return safe > 0 ? safe : 20;
  }

  /// The metrics of the scroll view the effect follows, or null.
  ScrollMetrics? get _metrics {
    final listenable = widget.scrollMetrics;
    if (listenable != null) return listenable.value;
    final controller = widget.controller;
    if (controller == null || !controller.hasClients) return null;
    final positions = controller.positions;
    if (positions.length != 1) return null;
    return positions.single;
  }

  /// How far the content is under the edge: null without a controller or
  /// metrics, which keeps the effect on; 0 until the scroll view has laid
  /// out, so the effect doesn't show for a frame at rest.
  double? get _underneath {
    if (widget.controller == null && widget.scrollMetrics == null) {
      return null;
    }
    final metrics = _metrics;
    if (metrics == null ||
        !metrics.hasContentDimensions ||
        !metrics.hasPixels) {
      return 0;
    }
    final value = widget.edge == CNScrollEdge.top
        ? metrics.pixels - metrics.minScrollExtent
        : metrics.maxScrollExtent - metrics.pixels;
    // Only how far, up to a point: the effect is either on or off.
    return value.clamp(0.0, 100.0);
  }

  void _onScroll() {
    final under = _underneath;
    if (under == _lastUnderneath) return;
    _lastUnderneath = under;
    _channel?.invokeMethod<void>('update', {'underneath': under});
  }

  Map<String, Object?> _params(BuildContext context) => {
    'edge': widget.edge.name,
    'style': widget.style.name,
    'band': _band(context),
    'rtBand': widget.reduceTransparencyHeight,
    'isDark': _isDark,
    'color': _color(context),
    'underneath': _underneath,
    'cornerRadius': widget.cornerRadius,
  };

  void _syncIfNeeded(BuildContext context) {
    final channel = _channel;
    if (channel == null) return;
    final band = _band(context);
    final rtBand = widget.reduceTransparencyHeight;
    final dark = _isDark;
    final style = widget.style.name;
    final color = _color(context);
    final cornerRadius = widget.cornerRadius;
    if (band == _lastBand &&
        rtBand == _lastRtBand &&
        dark == _lastDark &&
        style == _lastStyle &&
        color == _lastColor &&
        cornerRadius == _lastCornerRadius) {
      return;
    }
    _lastBand = band;
    _lastRtBand = rtBand;
    _lastDark = dark;
    _lastStyle = style;
    _lastColor = color;
    _lastCornerRadius = cornerRadius;
    channel.invokeMethod<void>('update', {
      'band': band,
      'rtBand': rtBand,
      'isDark': dark,
      'style': style,
      'color': color,
      'cornerRadius': cornerRadius,
    });
  }

  void _onCreated(int id) {
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('CNScrollEdgeEffect_$id');
    _channel = channel;
    channel.setMethodCallHandler(_onMethodCall);
    _lastBand = _band(context);
    _lastRtBand = widget.reduceTransparencyHeight;
    _lastDark = _isDark;
    _lastStyle = widget.style.name;
    _lastColor = _color(context);
    _lastCornerRadius = widget.cornerRadius;
    // The native view starts in this appearance and reports only switches.
    // Report it once here, so content that followed an earlier effect (one
    // removed while dark, say) matches this one.
    _lastAppearance = _isDark ? Brightness.dark : Brightness.light;
    widget.onAppearanceChanged?.call(_lastAppearance!);
    // The view was created with the value from the build, before the scroll
    // view's layout: always send the current one once.
    _lastUnderneath = double.nan;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(channel, _channel)) _onScroll();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!CNScrollEdgeEffect.isSupported) return const SizedBox.shrink();
    _syncIfNeeded(context);
    // The view is as tall as the taller band, so it keeps its size when the
    // setting changes; the native view picks the band.
    final rtBand = widget.reduceTransparencyHeight;
    final band = math.max(_band(context), rtBand ?? 0);
    final view = CNSliceBridge(
      child: UiKitView(
        viewType: 'CNScrollEdgeEffect',
        creationParams: _params(context),
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _onCreated,
        hitTestBehavior: PlatformViewHitTestBehavior.transparent,
      ),
    );
    return Align(
      alignment: widget.edge == CNScrollEdge.top
          ? Alignment.topCenter
          : Alignment.bottomCenter,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: SizedBox(
            width: double.infinity,
            height: band + CNScrollEdgeEffect._tail,
            child: view,
          ),
        ),
      ),
    );
  }
}
