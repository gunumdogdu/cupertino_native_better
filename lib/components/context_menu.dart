import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../utils/native_context_menu.dart';
import '../utils/native_menu_callbacks.dart';
import '../utils/slice_bridge.dart';
import '../utils/theme_helper.dart';
import 'popup_menu_button.dart';

/// Holds back the `previewBuilder` picture by this long before it is sent
/// to the native side, as a slow device would (#213). Only for the example
/// app's test screen and for tests (it isn't exported); null in apps.
Duration? debugContextMenuDetailDelay;

/// [image] as raw pixels for the native side, which reads them faster than
/// a PNG it would have to decode, and this side to encode (#213).
Future<Map<String, Object>?> _encodePreview(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (data == null) return null;
  return {
    'rgba': data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    'pixelWidth': image.width,
    'pixelHeight': image.height,
  };
}

/// Opens a native context menu for its [child]: a secondary click (right
/// click, two-finger click) or a Control-click on macOS, a long press on iOS.
///
/// The menu is built from the same entries as [CNPopupMenuButton] —
/// [CNPopupMenuItem] (icon, subtitle, checked, destructive, disabled),
/// [CNPopupMenuDivider] and [CNPopupMenuSubmenu] — and reports the chosen
/// item's path to [onSelected], as [CNPopupMenuButton.onPathSelected] does:
/// `[2]` is `items[2]`, `[3, 1]` the second entry of the submenu at
/// `items[3]`. Dividers count in every index.
///
/// - **macOS**: an `NSMenu` opens with its top-left corner at the pointer,
///   as every context menu on the Mac does. SF Symbol icons stay visible on
///   macOS 27, which otherwise hides menu item images. Destructive items are
///   drawn in the system red.
/// - **iOS 17.4+**: a long press opens the system `UIMenu` from the point
///   that was pressed (a secondary click with a pointer does too), with
///   Liquid Glass on iOS 26. Below iOS 17.4, which cannot open a menu
///   without a touch on its own button, the menu is shown as a
///   `CupertinoActionSheet`. With [showsPreview] (any iOS) the long press
///   instead lifts a preview of the child above the dimmed screen, as a
///   system context menu does.
/// - **Other platforms**: the `CupertinoActionSheet` fallback of
///   [CNPopupMenuButton], opened by a long press or a secondary click.
///
/// ```dart
/// CNContextMenu(
///   items: const [
///     CNPopupMenuItem(label: 'Copy', icon: CNSymbol('doc.on.doc')),
///     CNPopupMenuItem(
///       label: 'Share',
///       subtitle: 'AirDrop, Messages, Mail',
///       icon: CNSymbol('square.and.arrow.up'),
///     ),
///     CNPopupMenuDivider(),
///     CNPopupMenuItem(
///       label: 'Delete',
///       icon: CNSymbol('trash'),
///       isDestructive: true,
///     ),
///   ],
///   onSelected: (path) => debugPrint('chose $path'),
///   child: const PhotoTile(),
/// )
/// ```
///
/// The child keeps its own gestures: a tap still reaches a button inside it.
/// On iOS, screen readers get the menu as the child's long-press action
/// (VoiceOver: double-tap and hold), opened at the child's centre. On macOS
/// VoiceOver cannot open it: Flutter's macOS embedder exposes no "show menu"
/// action. Offer the same commands another way, such as a
/// [CNPopupMenuButton], where VoiceOver users need them.
class CNContextMenu extends StatefulWidget {
  /// Creates a native context menu region around [child].
  const CNContextMenu({
    super.key,
    required this.items,
    required this.onSelected,
    required this.child,
    this.enabled = true,
    this.enableHapticFeedback = true,
    this.showsPreview = false,
    this.previewCornerRadius = 12,
    this.previewBuilder,
    this.previewSize,
  });

  /// Entries of the menu: items, dividers and submenus.
  final List<CNPopupMenuEntry> items;

  /// Called with the path to the chosen item. Not called when the menu is
  /// closed without a choice.
  final ValueChanged<List<int>> onSelected;

  /// The region that opens the menu.
  final Widget child;

  /// Whether the menu opens. When false the child is shown as is.
  final bool enabled;

  /// Whether a long press that opens the menu gives haptic feedback (iOS).
  final bool enableHapticFeedback;

  /// iOS: whether a long press lifts a preview of [child], as a system
  /// context menu does in Photos or Messages: the child rises above the
  /// blurred screen with the menu beside it, and settles back when the menu
  /// closes (#138). Off, the menu opens at the pressed point with nothing
  /// lifted. macOS menus have no preview.
  ///
  /// A menu opened from code is a button menu, which UIKit never shows with
  /// a preview, so with this on a clear native view with a
  /// `UIContextMenuInteraction` is laid over the child, and the child is
  /// drawn to an image when the finger goes down. A tap still reaches the
  /// child; a long press goes to the native view. Each such region is a
  /// platform view, so in a long list keep it to the rows that need it.
  final bool showsPreview;

  /// The corner radius of the lifted preview's platter, when [showsPreview]
  /// is on. Match the child's own corners, e.g. 12 for a card.
  final double previewCornerRadius;

  /// iOS, with [showsPreview]: builds the widget the long press lifts in
  /// place of [child], as Photos lifts the whole photo from a square
  /// thumbnail (#209). The child rises, turns into this widget above the
  /// blurred screen, and turns back into the child when the menu closes.
  /// Null (the default) lifts [child] itself.
  ///
  /// The widget is built in this widget's context, so it sees the same
  /// theme and inherited state as [child], with no safe-area padding or
  /// keyboard insets, as it floats clear of the screen's edges. It is built
  /// off screen when a finger goes down, laid out at [previewSize], and
  /// shown as a picture: it doesn't take taps, and it is drawn again if it
  /// repaints while the menu is up (an image it shows comes in). Native
  /// views inside it, such as other CN widgets, are not in the picture.
  final WidgetBuilder? previewBuilder;

  /// The size of the [previewBuilder] widget, in logical pixels. Null lays
  /// it out at its own size, no wider than the screen less 16 on each side
  /// and no taller than two thirds of the screen.
  final Size? previewSize;

  @override
  State<CNContextMenu> createState() => CNContextMenuState();
}

/// State of a [CNContextMenu]; [showMenu] opens the menu from code.
class CNContextMenuState extends State<CNContextMenu> {
  bool _showing = false;

  /// The child's repaint boundary, drawn for the lifted preview.
  final GlobalKey _previewKey = GlobalKey();

  /// The channel of the native preview view (`showsPreview` on iOS).
  MethodChannel? _previewChannel;
  bool? _lastIsDark;

  /// The callback of each menu sent to the preview view, which reports the
  /// version of the menu a choice came from: a menu that is open keeps its
  /// entries while the widget is rebuilt with new ones (#259).
  final NativeMenuCallbacks<ValueChanged<List<int>>> _menuCallbacks =
      NativeMenuCallbacks();
  MethodChannel? _menuSentTo;
  int _menuTicket = 0;

  /// The `previewBuilder` widget, built off screen in the overlay from when a
  /// finger goes down until the menu closes (#209).
  final OverlayPortalController _detailPortal = OverlayPortalController();
  final GlobalKey _detailKey = GlobalKey();
  bool _detailSending = false;
  bool _detailRepainted = false;
  bool _detailFramePending = false;

  /// Takes the off-screen widget down when a press didn't open the menu.
  Timer? _detailTimeout;

  bool get _wantsPreview =>
      widget.showsPreview &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void didUpdateWidget(covariant CNContextMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    final channel = _previewChannel;
    if (channel == null) return;
    if (!identical(oldWidget.items, widget.items)) {
      _sendMenu();
    } else {
      _menuCallbacks.refresh(widget.onSelected);
    }
    if ((oldWidget.previewBuilder == null) != (widget.previewBuilder == null)) {
      channel
          .invokeMethod<void>('setUsesDetailPreview', {
            'enabled': widget.previewBuilder != null,
          })
          .catchError((_) {});
    }
    if (oldWidget.previewCornerRadius != widget.previewCornerRadius) {
      channel
          .invokeMethod<void>('setCornerRadius', {
            'radius': widget.previewCornerRadius,
          })
          .catchError((_) {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final channel = _previewChannel;
    if (channel == null) return;
    final isDark = ThemeHelper.isDark(context);
    if (isDark != _lastIsDark) {
      _lastIsDark = isDark;
      channel
          .invokeMethod<void>('setBrightness', {'isDark': isDark})
          .catchError((_) {});
    }
  }

  void _onPreviewViewCreated(int id) {
    final channel = MethodChannel('CNContextMenuPreview_$id');
    _previewChannel = channel;
    _lastIsDark = ThemeHelper.isDark(context);
    channel.setMethodCallHandler((call) async {
      if (!mounted) return null;
      if (call.method == 'opened') _detailTimeout?.cancel();
      if (call.method == 'closed') _hideDetail();
      if (call.method == 'selected' && widget.enabled) {
        final args = call.arguments as Map?;
        final path = args?['path'] as List?;
        if (path != null && path.isNotEmpty) {
          final onSelected =
              _menuCallbacks.callbackFor(args?['version']) ?? widget.onSelected;
          onSelected(
            List<int>.unmodifiable(path.map((e) => (e as num).toInt())),
          );
        }
      }
      return null;
    });
    _sendMenu();
  }

  Future<void> _sendMenu() async {
    final channel = _previewChannel;
    if (channel == null) return;
    final ticket = ++_menuTicket;
    final items = widget.items;
    final onSelected = widget.onSelected;
    final menu = await encodeNativeContextMenu(context, items);
    // A newer menu is on its way, or the view is gone.
    if (menu == null ||
        ticket != _menuTicket ||
        !identical(channel, _previewChannel)) {
      return;
    }
    final changed = _menuCallbacks.update(
      menu,
      menuCallback(
        shownItems: items,
        shownCallback: onSelected,
        currentItems: widget.items,
        currentCallback: widget.onSelected,
      ),
    );
    if (!changed && identical(channel, _menuSentTo)) return;
    _menuSentTo = channel;
    await channel
        .invokeMethod<void>('setMenu', {
          'menu': menu,
          'version': _menuCallbacks.version,
        })
        .catchError((_) {});
  }

  /// Draws the child for the lifted preview when a finger goes down, well
  /// before the long press opens the menu.
  Future<void> _sendPreview() async {
    final channel = _previewChannel;
    final boundary = _previewKey.currentContext?.findRenderObject();
    if (channel == null ||
        boundary is! RenderRepaintBoundary ||
        !boundary.hasSize ||
        !boundary.attached) {
      return;
    }
    try {
      final ratio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 3.0;
      final image = await boundary.toImage(pixelRatio: ratio);
      final pixels = await _encodePreview(image);
      image.dispose();
      if (pixels == null) return;
      await channel.invokeMethod<void>('setPreview', pixels);
    } catch (_) {
      // Not painted yet, or the view is gone: no preview this time.
    }
  }

  /// Builds the `previewBuilder` widget off screen when a finger goes down,
  /// so its picture is on the native side before the long press opens the
  /// menu (#209).
  void _showDetail() {
    if (widget.previewBuilder == null ||
        _previewChannel == null ||
        Overlay.maybeOf(context) == null) {
      return;
    }
    _detailTimeout?.cancel();
    // Up if the press opens the menu; down if it doesn't.
    _detailTimeout = Timer(const Duration(seconds: 2), _hideDetail);
    if (_detailPortal.isShowing) {
      _onDetailPainted();
    } else {
      _detailPortal.show();
    }
  }

  void _hideDetail() {
    _detailTimeout?.cancel();
    _detailTimeout = null;
    _detailRepainted = false;
    if (_detailPortal.isShowing) _detailPortal.hide();
  }

  /// The off-screen widget painted: draw it once that frame is done.
  void _onDetailPainted() {
    if (_detailFramePending) return;
    _detailFramePending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _detailFramePending = false;
      _sendDetail();
    });
  }

  Future<void> _sendDetail() async {
    if (_detailSending) {
      _detailRepainted = true;
      return;
    }
    final channel = _previewChannel;
    final boundary = _detailKey.currentContext?.findRenderObject();
    if (!mounted ||
        channel == null ||
        boundary is! RenderRepaintBoundary ||
        !boundary.hasSize ||
        !boundary.attached) {
      return;
    }
    _detailSending = true;
    try {
      final size = boundary.size;
      final ratio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 3.0;
      final image = await boundary.toImage(pixelRatio: ratio);
      final pixels = await _encodePreview(image);
      image.dispose();
      final delay = debugContextMenuDetailDelay;
      if (delay != null) await Future<void>.delayed(delay);
      // Not once the menu has closed: a later press would start with it.
      if (pixels != null &&
          identical(channel, _previewChannel) &&
          _detailPortal.isShowing) {
        await channel.invokeMethod<void>('setDetailPreview', {
          ...pixels,
          'width': size.width,
          'height': size.height,
        });
      }
    } catch (_) {
      // Not painted yet, or the view is gone: the child lifts this time.
    } finally {
      _detailSending = false;
      if (_detailRepainted && _detailPortal.isShowing) {
        _detailRepainted = false;
        _onDetailPainted();
      }
    }
  }

  /// Opens the menu at [globalPosition], or at the centre of the child when
  /// null. Does nothing while the menu is already open.
  Future<void> showMenu({Offset? globalPosition}) async {
    if (_showing || !widget.enabled || widget.items.isEmpty) return;
    final position = globalPosition ?? _centre();
    if (position == null) return;
    _showing = true;
    // The menu keeps these entries while it is open, whatever the widget is
    // rebuilt with: a choice runs the callback that came with them (#259).
    final items = widget.items;
    final onSelected = widget.onSelected;
    try {
      final path = await showNativeContextMenu(
        context,
        items: items,
        globalPosition: position,
      );
      if (path != null && path.isNotEmpty && mounted) {
        menuCallback(
          shownItems: items,
          shownCallback: onSelected,
          currentItems: widget.items,
          currentCallback: widget.onSelected,
        )(List<int>.unmodifiable(path));
      }
    } finally {
      _showing = false;
    }
  }

  @override
  void dispose() {
    // A menu left open by a region that is gone could only report to no one.
    if (_showing) dismissNativeContextMenu();
    _detailTimeout?.cancel();
    super.dispose();
  }

  Offset? _centre() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  void _onLongPress(LongPressStartDetails details) {
    if (widget.enableHapticFeedback) HapticFeedback.mediumImpact();
    showMenu(globalPosition: details.globalPosition);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || widget.items.isEmpty) return widget.child;
    final platform = defaultTargetPlatform;
    final isDesktop =
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.windows ||
        platform == TargetPlatform.linux;

    return Semantics(
      onLongPress: () => showMenu(),
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: <Type, GestureRecognizerFactory>{
          TapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                () => TapGestureRecognizer(debugOwner: this),
                (t) =>
                    t.onSecondaryTapUp = (d) =>
                        showMenu(globalPosition: d.globalPosition),
              ),
          // A long press is the touch gesture for a context menu; with a
          // mouse it is not, so desktops leave it to the child. With a
          // preview, the native view over the child takes the long press.
          if (!isDesktop && !_wantsPreview)
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer
                >(
                  () => LongPressGestureRecognizer(debugOwner: this),
                  (l) => l.onLongPressStart = _onLongPress,
                ),
          if (platform == TargetPlatform.macOS)
            ControlClickGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  ControlClickGestureRecognizer
                >(
                  () => ControlClickGestureRecognizer(debugOwner: this),
                  (c) =>
                      c.onControlClick = (position) =>
                          showMenu(globalPosition: position),
                ),
        },
        child: _wantsPreview ? _withPreviewView(context) : widget.child,
      ),
    );
  }

  /// The child under the native view whose context menu interaction lifts
  /// its preview (#138).
  Widget _withPreviewView(BuildContext context) {
    final stack = _ChildFirstHitStack(
      children: [
        RepaintBoundary(key: _previewKey, child: widget.child),
        Positioned.fill(
          child: CNSliceBridge(
            child: UiKitView(
              viewType: 'CNContextMenuPreview',
              // The child under it keeps its taps; only a long press, once it
              // wins, goes to the native view (see _ChildFirstHitStack).
              hitTestBehavior: PlatformViewHitTestBehavior.translucent,
              creationParams: <String, Object?>{
                'cornerRadius': widget.previewCornerRadius,
                'isDark': ThemeHelper.isDark(context),
                'usesDetailPreview': widget.previewBuilder != null,
              },
              creationParamsCodec: const StandardMessageCodec(),
              onPlatformViewCreated: _onPreviewViewCreated,
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<LongPressGestureRecognizer>(
                  () => LongPressGestureRecognizer(debugOwner: this)
                    ..onLongPressDown = (_) {
                      _sendPreview();
                      _showDetail();
                    }
                    ..onLongPressCancel = _hideDetail,
                ),
              },
            ),
          ),
        ),
      ],
    );
    // Always there, shown only with a builder: adding or removing the
    // builder doesn't move the native view in the tree, which would create
    // it again.
    return OverlayPortal(
      controller: _detailPortal,
      overlayChildBuilder: _buildDetail,
      child: stack,
    );
  }

  /// The `previewBuilder` widget, laid out off screen to be drawn (#209).
  Widget _buildDetail(BuildContext context) {
    final builder = widget.previewBuilder;
    if (builder == null) return const SizedBox.shrink();
    final screen = MediaQuery.sizeOf(context);
    final size = widget.previewSize;
    // A preview floats above the screen, clear of its edges and the
    // keyboard, as UIKit's preview platter does: no safe area, so a scroll
    // view inside isn't padded by the status bar.
    final data = MediaQuery.of(context)
        .removePadding(
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
        )
        .removeViewInsets(
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
        );
    Widget preview = MediaQuery(
      data: data,
      child: Builder(builder: builder),
    );
    preview = size != null
        ? SizedBox.fromSize(size: size, child: preview)
        : ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(0, screen.width - 32),
              maxHeight: screen.height * 2 / 3,
            ),
            child: preview,
          );
    return Positioned(
      // Past the right edge of the screen: drawn to a picture, never seen.
      left: screen.width + 64,
      top: 0,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: _PaintNotifyingBoundary(
            key: _detailKey,
            onPaint: _onDetailPainted,
            child: preview,
          ),
        ),
      ),
    );
  }
}

/// A [RepaintBoundary] that reports each time it paints, so the off-screen
/// preview is drawn again when it changes (#209).
class _PaintNotifyingBoundary extends SingleChildRenderObjectWidget {
  const _PaintNotifyingBoundary({
    super.key,
    required this.onPaint,
    super.child,
  });

  final VoidCallback onPaint;

  @override
  RenderRepaintBoundary createRenderObject(BuildContext context) =>
      _RenderPaintNotifyingBoundary(onPaint);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPaintNotifyingBoundary renderObject,
  ) {
    renderObject.onPaint = onPaint;
  }
}

class _RenderPaintNotifyingBoundary extends RenderRepaintBoundary {
  _RenderPaintNotifyingBoundary(this.onPaint);

  VoidCallback onPaint;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    onPaint();
  }
}

/// A [Stack] that hit-tests its children in paint order, every one of them.
///
/// The preview's native view is painted over the child, but a platform
/// view's gesture team always holds its own captain, which never gives up:
/// a gesture nothing else claims goes to the arena member that joined first,
/// and with the native view hit first that was always the native view, so a
/// tap never reached the child. Hit first, the child's recognizers join the
/// arena first and win a tap, while the native view's long press still wins
/// a long press.
///
/// It passes its own constraints on to the child, so the child is laid out
/// as it is without a preview: a stack's default loose constraints let a
/// child in an `Expanded` or a tight `SizedBox` shrink to its content.
class _ChildFirstHitStack extends Stack {
  const _ChildFirstHitStack({required super.children})
    : super(fit: StackFit.passthrough);

  @override
  RenderStack createRenderObject(BuildContext context) {
    return _RenderChildFirstHitStack(
      alignment: alignment,
      textDirection: textDirection ?? Directionality.maybeOf(context),
      fit: fit,
      clipBehavior: clipBehavior,
    );
  }
}

class _RenderChildFirstHitStack extends RenderStack {
  _RenderChildFirstHitStack({
    super.alignment,
    super.textDirection,
    super.fit,
    super.clipBehavior,
  });

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    var hit = false;
    var child = firstChild;
    while (child != null) {
      final parentData = child.parentData! as StackParentData;
      final current = child;
      hit =
          result.addWithPaintOffset(
            offset: parentData.offset,
            position: position,
            hitTest: (result, transformed) =>
                current.hitTest(result, position: transformed),
          ) ||
          hit;
      child = parentData.nextSibling;
    }
    return hit;
  }
}

/// Recognizes a Control-click (primary mouse button with Control held), the
/// Mac's other context-menu click, and wins the gesture arena at once, so
/// the child does not also take it as a tap.
@visibleForTesting
class ControlClickGestureRecognizer extends OneSequenceGestureRecognizer {
  /// Creates a Control-click recognizer.
  ControlClickGestureRecognizer({super.debugOwner});

  /// Called with the global position of the click when the button is
  /// released.
  void Function(Offset globalPosition)? onControlClick;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    return event.kind == PointerDeviceKind.mouse &&
        event.buttons == kPrimaryMouseButton &&
        HardwareKeyboard.instance.isControlPressed &&
        super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent) {
      stopTrackingPointer(event.pointer);
      onControlClick?.call(event.position);
    } else if (event is PointerCancelEvent) {
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'control click';
}
