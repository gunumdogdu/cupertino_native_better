import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../style/icon_fit.dart';

/// Detects image format from asset path or image data.
///
/// Returns the format string ('png', 'svg', 'jpg', 'jpeg', etc.) based on:
/// 1. File extension from [assetPath] if provided
/// 2. Image data magic bytes if [imageData] is provided
/// 3. Returns null if format cannot be determined
String? detectImageFormat(String? assetPath, Uint8List? imageData) {
  // First, try to detect from file extension
  if (assetPath != null && assetPath.isNotEmpty) {
    final extension = assetPath.split('.').last.toLowerCase();
    if (extension == 'svg') return 'svg';
    if (extension == 'png') return 'png';
    if (extension == 'jpg' || extension == 'jpeg') return 'jpg';
    if (extension == 'gif') return 'gif';
    if (extension == 'webp') return 'webp';
  }

  // If no extension or format not detected, try to detect from image data magic bytes
  if (imageData != null && imageData.length >= 4) {
    // PNG: 89 50 4E 47 (PNG signature)
    if (imageData[0] == 0x89 &&
        imageData[1] == 0x50 &&
        imageData[2] == 0x4E &&
        imageData[3] == 0x47) {
      return 'png';
    }

    // JPEG: FF D8 FF
    if (imageData[0] == 0xFF && imageData[1] == 0xD8 && imageData[2] == 0xFF) {
      return 'jpg';
    }

    // GIF: 47 49 46 38 (GIF8)
    if (imageData[0] == 0x47 &&
        imageData[1] == 0x49 &&
        imageData[2] == 0x46 &&
        imageData[3] == 0x38) {
      return 'gif';
    }

    // SVG: Check if it starts with '<' or contains 'svg' in the first bytes
    // SVG files are XML, so they typically start with '<' or whitespace followed by '<'
    final firstBytes = String.fromCharCodes(imageData.take(100));
    if (firstBytes.trim().startsWith('<') &&
        (firstBytes.contains('<svg') || firstBytes.contains('SVG'))) {
      return 'svg';
    }
  }

  // Default to PNG if we have image data but can't determine format
  // (PNG is the most common format for icons)
  if (imageData != null) {
    return 'png';
  }

  return null;
}

/// Resolves asset path based on device pixel ratio, similar to Flutter's automatic asset selection.
///
/// Flutter automatically picks assets from folders like:
/// - `icons/` (1x)
/// - `icons/2.0x/` (2x)
/// - `icons/3.0x/` (3x)
///
/// This function does the same for native platform views:
/// 1. Tries to find asset at the exact pixel ratio (e.g., 3.0x for @3x devices)
/// 2. If not found, picks the closest bigger size
/// 3. Falls back to the original path if no resolution-specific asset is found
///
/// - [assetPath]: The base asset path (e.g., "assets/icons/checkcircle.png")
/// - [devicePixelRatio]: Optional device pixel ratio (defaults to current device)
/// - Returns: Resolved asset path or original path if no resolution-specific asset found
Future<String> resolveAssetPathForPixelRatio(
  String assetPath, {
  double? devicePixelRatio,
}) async {
  // Get device pixel ratio if not provided
  final pixelRatio =
      devicePixelRatio ??
      ui.PlatformDispatcher.instance.views.first.devicePixelRatio;

  // Round to nearest 0.5 (1.0, 1.5, 2.0, 2.5, 3.0, etc.)
  final roundedRatio = (pixelRatio * 2).round() / 2.0;

  // Extract directory and filename from path
  final pathParts = assetPath.split('/');
  if (pathParts.isEmpty) return assetPath;

  final fileName = pathParts.last;
  final directory = pathParts.length > 1
      ? pathParts.sublist(0, pathParts.length - 1).join('/')
      : '';

  // Try exact ratio first (e.g., 3.0x)
  final exactRatioPath = roundedRatio == 1.0
      ? assetPath
      : '$directory/${roundedRatio}x/$fileName';

  if (await _assetExists(exactRatioPath)) {
    return exactRatioPath;
  }

  // If exact ratio not found, try to find closest bigger size
  // Common ratios: 1.0, 1.5, 2.0, 2.5, 3.0, 4.0
  final possibleRatios = [1.0, 1.5, 2.0, 2.5, 3.0, 4.0];

  // Find all bigger ratios
  final biggerRatios = possibleRatios.where((r) => r > roundedRatio).toList()
    ..sort();

  // Try each bigger ratio until we find one that exists
  for (final ratio in biggerRatios) {
    final ratioPath = ratio == 1.0
        ? assetPath
        : '$directory/${ratio}x/$fileName';
    if (await _assetExists(ratioPath)) {
      return ratioPath;
    }
  }

  // Fallback to original path
  return assetPath;
}

/// Checks if an asset exists in the Flutter asset bundle.
Future<bool> _assetExists(String assetPath) async {
  try {
    await rootBundle.load(assetPath);
    return true;
  } catch (e) {
    return false;
  }
}

/// Renders in flight or already finished, keyed by everything that affects
/// the output bytes.
///
/// Futures are cached rather than results, so concurrent callers for the same
/// icon share one rasterisation instead of racing. Returning the *identical*
/// `Future` on every call also matters to the widgets: several of them build
/// `FutureBuilder(future: iconDataToImageBytes(...))` inside `build()`, and
/// `FutureBuilder` only re-subscribes when the future's identity changes — so
/// a stable instance means no re-render and no placeholder flash on rebuild.
final Map<String, Future<Uint8List?>> _iconBytesCache =
    <String, Future<Uint8List?>>{};

/// Upper bound on [_iconBytesCache]. An app has a fixed icon set, but `size`
/// is caller-supplied and can be animated, so the map needs a ceiling. Eviction
/// is oldest-first — Dart preserves insertion order.
const int _kIconBytesCacheLimit = 256;

/// Drops every memoised icon rasterisation.
///
/// Rarely needed: entries are keyed by size and device pixel ratio, so a
/// display change or a resize does not return stale bytes. Exposed for tests
/// and for apps that swap icon fonts at runtime.
void clearIconImageCache() => _iconBytesCache.clear();

/// Renders an [IconData] to PNG bytes for use in native platform views.
///
/// The [size] parameter is the logical font size of the glyph. The output
/// is always a square `size × size` logical-pixel bitmap. This keeps the
/// embedded icon's effective dimensions consistent regardless of how much
/// line-box leading the source font reports — so native containers like
/// UITabBar lay out a predictable distance between icon and label.
///
/// [fit] says what fills the square: the glyph's visible ink, centered
/// ([CNIconFit.ink], the default), or its em box, as Flutter's `Icon` draws
/// it ([CNIconFit.emBox]).
///
/// Results are memoised per (glyph, font, size, colour, fit, device pixel
/// ratio); see [clearIconImageCache].
Future<Uint8List?> iconDataToImageBytes(
  IconData iconData, {
  double size = 25.0,
  Color color = CupertinoColors.black,
  CNIconFit fit = CNIconFit.ink,
}) {
  final double pixelRatio =
      ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
  final String key =
      '${iconData.codePoint}|${iconData.fontFamily}|${iconData.fontPackage}'
      '|${size.toStringAsFixed(3)}|${pixelRatio.toStringAsFixed(3)}'
      '|${color.toARGB32()}|${fit.name}';

  final Future<Uint8List?>? cached = _iconBytesCache[key];
  if (cached != null) return cached;

  if (_iconBytesCache.length >= _kIconBytesCacheLimit) {
    _iconBytesCache.remove(_iconBytesCache.keys.first);
  }

  final Future<Uint8List?> pending = _renderIconToImageBytes(
    iconData,
    size: size,
    color: color,
    fit: fit,
    pixelRatio: pixelRatio,
  );
  _iconBytesCache[key] = pending;
  // A null result means the glyph could not be rasterised. Don't hold onto
  // that — the next caller should be free to try again.
  pending
      .then((Uint8List? bytes) {
        if (bytes == null) _iconBytesCache.remove(key);
      })
      .catchError((Object _) {
        _iconBytesCache.remove(key);
      });
  return pending;
}

/// Does the actual rasterisation for [iconDataToImageBytes].
///
/// Three passes:
///   1. Paint the glyph onto a generously padded canvas (TextPainter
///      reports line-box metrics, not glyph metrics — we can't ask the
///      engine ahead of time how far the glyph overflows).
///   2. Scan the alpha channel to find the actual non-transparent bounds.
///   3. Re-blit into a `size × size` canvas: for [CNIconFit.ink] the
///      cropped glyph, centered and scaled to fill it; for
///      [CNIconFit.emBox] the glyph's em box, 1:1, scaled down only if the
///      ink reaches past it (FontAwesome-style overflowing glyphs).
Future<Uint8List?> _renderIconToImageBytes(
  IconData iconData, {
  required double size,
  required Color color,
  required CNIconFit fit,
  required double pixelRatio,
}) async {
  try {
    // Rasterise the glyph at twice the device pixel ratio. Pass 3 scales the
    // cropped ink to FILL a `size * pixelRatio` output, which for a typical
    // icon font is a slight upscale — and at 1x there is no sub-pixel detail
    // to upscale from, so thin strokes come out with staircase edges.
    //
    // Only the canvas is scaled, not the font size. Scaling both (4x linear,
    // 16x the pixels) measures better but is not distinguishable at real icon
    // sizes, and the intermediate buffer is walked pixel-by-pixel below to
    // find the ink bounds.
    const double supersample = 2.0;
    final double canvasScale = pixelRatio * supersample;

    final bool emBox = fit == CNIconFit.emBox;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(iconData.codePoint),
        style: TextStyle(
          inherit: false,
          color: color,
          fontSize: size,
          fontFamily: iconData.fontFamily,
          package: iconData.fontPackage,
          // As Flutter's `Icon` lays out its glyph: a line exactly `size`
          // tall with the font's body centered in it, so the em box is the
          // painter's box.
          height: emBox ? 1.0 : null,
          leadingDistribution: emBox ? TextLeadingDistribution.even : null,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final double padding = size;
    final double logicalWidth = painter.width + padding * 2;
    final double logicalHeight = painter.height + padding * 2;
    final int paddedPixelWidth = (logicalWidth * canvasScale).ceil();
    final int paddedPixelHeight = (logicalHeight * canvasScale).ceil();

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder)..scale(canvasScale);
    painter.paint(canvas, Offset(padding, padding));
    final ui.Image paddedImage = await recorder.endRecording().toImage(
      paddedPixelWidth,
      paddedPixelHeight,
    );

    final ByteData? rgbaData = await paddedImage.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (rgbaData == null) {
      paddedImage.dispose();
      return null;
    }
    final Uint8List rgba = rgbaData.buffer.asUint8List();

    int minX = paddedPixelWidth;
    int minY = paddedPixelHeight;
    int maxX = -1;
    int maxY = -1;
    for (int y = 0; y < paddedPixelHeight; y++) {
      final int rowOffset = y * paddedPixelWidth * 4;
      for (int x = 0; x < paddedPixelWidth; x++) {
        if (rgba[rowOffset + x * 4 + 3] != 0) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }

    if (maxX < 0) {
      // Nothing was painted (e.g. unknown glyph for the requested font).
      paddedImage.dispose();
      return null;
    }

    final double glyphPixelWidth = (maxX - minX + 1).toDouble();
    final double glyphPixelHeight = (maxY - minY + 1).toDouble();
    final int outputPixelSize = (size * pixelRatio).ceil();

    // The part of the padded canvas that fills the output square.
    final Rect source;
    if (emBox) {
      // The em box: a `size × size` square centered on the painter's box,
      // as `Icon` centers its glyph in its `size × size` SizedBox. It grows
      // around its center, and so scales the glyph down, only as far as
      // needed to take in ink that reaches past it.
      final double centerX = (padding + painter.width / 2) * canvasScale;
      final double centerY = (padding + painter.height / 2) * canvasScale;
      double half = size * canvasScale / 2;
      for (final double reach in <double>[
        centerX - minX,
        maxX + 1 - centerX,
        centerY - minY,
        maxY + 1 - centerY,
      ]) {
        if (reach > half) half = reach;
      }
      source = Rect.fromLTRB(
        centerX - half,
        centerY - half,
        centerX + half,
        centerY + half,
      );
    } else {
      source = Rect.fromLTWH(
        minX.toDouble(),
        minY.toDouble(),
        glyphPixelWidth,
        glyphPixelHeight,
      );
    }

    // Re-blit [source] into a square `size × size` (logical pixels)
    // canvas, centered and scaled to FILL it (preserving aspect ratio).
    // For CNIconFit.ink the source is the visible glyph: icon fonts like
    // CupertinoIcons / Material Icons draw their glyphs inside the em box
    // with built-in padding, and filling the square with the ink makes
    // every glyph as large as the square allows. For CNIconFit.emBox the
    // source is the em box, so the glyph keeps that padding, 1:1.
    final double maxSourceDim = source.width > source.height
        ? source.width
        : source.height;
    final double fitScale = outputPixelSize / maxSourceDim;
    final double drawnWidth = source.width * fitScale;
    final double drawnHeight = source.height * fitScale;
    final double dstX = (outputPixelSize - drawnWidth) / 2.0;
    final double dstY = (outputPixelSize - drawnHeight) / 2.0;

    final ui.PictureRecorder squareRecorder = ui.PictureRecorder();
    final Canvas squareCanvas = Canvas(squareRecorder);
    squareCanvas.drawImageRect(
      paddedImage,
      source,
      Rect.fromLTWH(dstX, dstY, drawnWidth, drawnHeight),
      Paint()..filterQuality = FilterQuality.high,
    );
    final ui.Image squareImage = await squareRecorder.endRecording().toImage(
      outputPixelSize,
      outputPixelSize,
    );
    paddedImage.dispose();

    final ByteData? pngData = await squareImage.toByteData(
      format: ui.ImageByteFormat.png,
    );
    squareImage.dispose();

    return pngData?.buffer.asUint8List();
  } catch (e) {
    debugPrint('Error rendering icon to image: $e');
    return null;
  }
}
