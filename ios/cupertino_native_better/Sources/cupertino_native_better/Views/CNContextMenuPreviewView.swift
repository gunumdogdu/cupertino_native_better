import Flutter
import UIKit

/// `CNContextMenu(showsPreview: true)` on iOS: a clear view laid over the
/// child with a real `UIContextMenuInteraction`, so a long press lifts a
/// picture of the child above the blurred screen with the menu beside it,
/// as in Photos or Messages (#138).
///
/// A menu opened from code is a button menu, which UIKit never shows with a
/// preview; only an interaction that gets the touch itself does. Flutter
/// hands the touch over once its long-press recognizer on this view wins,
/// so a tap still reaches the child under it.
///
/// With `previewBuilder` (#209) the child lifts, then turns into a different
/// view, as Photos turns a square thumbnail into the whole photo: the
/// configuration's `previewProvider` gives a controller showing a picture of
/// the widget the builder returned, at that widget's size.
///
/// UIKit can ask for that controller before the picture has come in (the
/// widget is built, drawn and sent after the finger goes down, which takes
/// longer on a slower device). The controller then shows the child's
/// picture at the child's size, and turns into the widget's picture, at its
/// size, when that comes in (#213).
///
/// Channel `CNContextMenuPreview_<id>`:
/// - Dart → native: `setMenu {menu, version}` (encoded by
///   `encodePopupMenuEntries`),
///   `setPreview {rgba, pixelWidth, pixelHeight}` (the child, drawn when the
///   finger goes down), `setDetailPreview {rgba, pixelWidth, pixelHeight,
///   width, height}` (the builder's widget, drawn off screen when the finger
///   goes down), `setUsesDetailPreview {enabled}`, `setBrightness {isDark}`,
///   `setCornerRadius {radius}`. A picture is raw premultiplied RGBA pixels.
/// - native → Dart: `selected {path, version}` (the version of the menu that
///   was open: a menu sent while one is open shows from the next press, so
///   Dart runs the callback that came with the entries chosen, #259),
///   `opened`, `closed`.
final class CNContextMenuPreviewPlatformView: NSObject, FlutterPlatformView, UIContextMenuInteractionDelegate {
  private let channel: FlutterMethodChannel
  private let container: UIView
  /// The picture of the child, shown only while the menu is up: UIKit
  /// lifts it, and Flutter's own child is under it the rest of the time.
  private let previewImage = UIImageView()
  private var menuLevel: PopupMenuLevel?
  /// The version Dart gave `menuLevel`, reported back with a choice (#259).
  private var menuVersion: Int?
  private var cornerRadius: CGFloat = 12
  /// Whether the menu lifts the `previewBuilder` widget (#209).
  private var usesDetailPreview = false
  /// The picture of the `previewBuilder` widget for this press, and its
  /// size in points. Cleared when the menu closes, so a later press never
  /// shows an old picture.
  private var detailImage: UIImage?
  private var detailSize: CGSize = .zero
  private weak var detailController: CNContextMenuDetailPreviewController?

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "CNContextMenuPreview_\(viewId)", binaryMessenger: messenger)
    container = UIView(frame: frame)
    super.init()
    let dict = args as? [String: Any] ?? [:]
    if let r = dict["cornerRadius"] as? NSNumber { cornerRadius = CGFloat(r.doubleValue) }
    if let isDark = dict["isDark"] as? Bool { container.overrideUserInterfaceStyle = isDark ? .dark : .light }
    usesDetailPreview = dict["usesDetailPreview"] as? Bool ?? false

    container.backgroundColor = .clear
    // The child under it is what VoiceOver reads.
    container.isAccessibilityElement = false
    container.accessibilityElementsHidden = true
    previewImage.frame = container.bounds
    previewImage.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    previewImage.contentMode = .scaleToFill
    previewImage.alpha = 0
    previewImage.isUserInteractionEnabled = false
    container.addSubview(previewImage)
    container.addInteraction(UIContextMenuInteraction(delegate: self))

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(nil); return }
      let args = call.arguments as? [String: Any]
      switch call.method {
      case "setMenu":
        self.menuLevel = (args?["menu"] as? [String: Any]).map { PopupMenuLevel(dict: $0) }
        self.menuVersion = (args?["version"] as? NSNumber)?.intValue
        result(nil)
      case "setPreview":
        let width = self.container.bounds.width
        if let image = Self.picture(args, pointWidth: width > 0 ? width : nil) {
          self.previewImage.image = image
        }
        result(nil)
      case "setDetailPreview":
        if let width = (args?["width"] as? NSNumber)?.doubleValue,
           let height = (args?["height"] as? NSNumber)?.doubleValue,
           width > 0, height > 0,
           let image = Self.picture(args, pointWidth: CGFloat(width)) {
          self.detailImage = image
          self.detailSize = CGSize(width: width, height: height)
          // The menu is up already: its preview turns into this picture.
          self.detailController?.show(image, size: self.detailSize)
        }
        result(nil)
      case "setUsesDetailPreview":
        self.usesDetailPreview = args?["enabled"] as? Bool ?? false
        if !self.usesDetailPreview { self.detailImage = nil }
        result(nil)
      case "setCornerRadius":
        if let r = args?["radius"] as? NSNumber { self.cornerRadius = CGFloat(r.doubleValue) }
        result(nil)
      case "setBrightness":
        if let isDark = args?["isDark"] as? Bool {
          self.container.overrideUserInterfaceStyle = isDark ? .dark : .light
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { container }

  /// The picture in [args]: raw premultiplied RGBA pixels, at the scale that
  /// makes it [pointWidth] wide (the screen's when nil).
  private static func picture(_ args: [String: Any]?, pointWidth: CGFloat?) -> UIImage? {
    guard let data = args?["rgba"] as? FlutterStandardTypedData,
          let pixelWidth = (args?["pixelWidth"] as? NSNumber)?.intValue,
          let pixelHeight = (args?["pixelHeight"] as? NSNumber)?.intValue,
          pixelWidth > 0, pixelHeight > 0,
          data.data.count >= pixelWidth * pixelHeight * 4,
          let provider = CGDataProvider(data: data.data as CFData),
          let space = CGColorSpace(name: CGColorSpace.sRGB),
          let cgImage = CGImage(
            width: pixelWidth,
            height: pixelHeight,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: pixelWidth * 4,
            space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
          ) else { return nil }
    let scale = pointWidth.map { CGFloat(pixelWidth) / $0 } ?? UIScreen.main.scale
    return UIImage(cgImage: cgImage, scale: max(scale, 1), orientation: .up)
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  // MARK: - UIContextMenuInteractionDelegate

  func contextMenuInteraction(
    _ interaction: UIContextMenuInteraction,
    configurationForMenuAtLocation location: CGPoint
  ) -> UIContextMenuConfiguration? {
    guard let level = menuLevel else { return nil }
    let version = menuVersion
    let scale = container.window?.screen.scale ?? UIScreen.main.scale
    // UIKit asks for the controller as the menu comes up, after this (the
    // picture is drawn when the finger goes down). If the picture hasn't
    // come in by then, the controller starts with the child's (#213).
    let provider: UIContextMenuContentPreviewProvider? =
      usesDetailPreview ? { [weak self] in self?.makeDetailController() } : nil
    return UIContextMenuConfiguration(identifier: nil, previewProvider: provider) { [weak self] _ in
      let children = PopupMenuBuilder.elements(level: level, iconScale: scale) { path in
        var args: [String: Any] = ["path": path]
        if let version { args["version"] = version }
        self?.channel.invokeMethod("selected", arguments: args)
      }
      return UIMenu(title: "", children: children)
    }
  }

  private func makeDetailController() -> UIViewController? {
    let controller = CNContextMenuDetailPreviewController(cornerRadius: cornerRadius)
    controller.overrideUserInterfaceStyle = container.overrideUserInterfaceStyle
    if let image = detailImage {
      controller.show(image, size: detailSize)
    } else if let child = previewImage.image, container.bounds.width > 0 {
      // Not drawn yet: the child, until `setDetailPreview` brings it.
      controller.show(child, size: container.bounds.size)
    } else {
      return nil
    }
    detailController = controller
    return controller
  }

  private func targetedPreview() -> UITargetedPreview? {
    guard previewImage.image != nil, container.window != nil else { return nil }
    previewImage.alpha = 1
    let parameters = UIPreviewParameters()
    parameters.backgroundColor = .clear
    parameters.visiblePath = UIBezierPath(roundedRect: previewImage.bounds, cornerRadius: cornerRadius)
    return UITargetedPreview(view: previewImage, parameters: parameters)
  }

  func contextMenuInteraction(
    _ interaction: UIContextMenuInteraction,
    previewForHighlightingMenuWithConfiguration configuration: UIContextMenuConfiguration
  ) -> UITargetedPreview? {
    targetedPreview()
  }

  func contextMenuInteraction(
    _ interaction: UIContextMenuInteraction,
    previewForDismissingMenuWithConfiguration configuration: UIContextMenuConfiguration
  ) -> UITargetedPreview? {
    targetedPreview()
  }

  func contextMenuInteraction(
    _ interaction: UIContextMenuInteraction,
    willDisplayMenuFor configuration: UIContextMenuConfiguration,
    animator: UIContextMenuInteractionAnimating?
  ) {
    channel.invokeMethod("opened", arguments: nil)
  }

  func contextMenuInteraction(
    _ interaction: UIContextMenuInteraction,
    willEndFor configuration: UIContextMenuConfiguration,
    animator: UIContextMenuInteractionAnimating?
  ) {
    let done = { [weak self] in
      self?.previewImage.alpha = 0
      self?.detailImage = nil
      self?.channel.invokeMethod("closed", arguments: nil)
    }
    if let animator { animator.addCompletion(done) } else { done() }
  }
}

/// The `previewProvider` controller for `previewBuilder` (#209): a picture
/// of the builder's widget at its size.
final class CNContextMenuDetailPreviewController: UIViewController {
  private let imageView = UIImageView()
  private let cornerRadius: CGFloat

  init(cornerRadius: CGFloat) {
    self.cornerRadius = cornerRadius
    super.init(nibName: nil, bundle: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  override func loadView() {
    let root = UIView()
    root.backgroundColor = .clear
    root.layer.cornerRadius = cornerRadius
    root.layer.cornerCurve = .continuous
    root.clipsToBounds = true
    imageView.contentMode = .scaleAspectFill
    imageView.frame = root.bounds
    imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    root.addSubview(imageView)
    view = root
  }

  func show(_ image: UIImage, size: CGSize) {
    loadViewIfNeeded()
    imageView.image = image
    // On screen already (the child until the picture came in, #213): UIKit
    // animates the preview to the new size.
    preferredContentSize = size
  }
}

final class CNContextMenuPreviewViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CNContextMenuPreviewPlatformView(frame: frame, viewId: viewId, args: args, messenger: messenger)
  }
}
