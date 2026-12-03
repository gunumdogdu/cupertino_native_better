import Flutter
import UIKit
import SwiftUI

class CupertinoButtonPlatformView: NSObject, FlutterPlatformView {
  private let channel: FlutterMethodChannel
  private let container: CNLayoutReportingView
  private var button: UIButton?
  private var hostingController: UIHostingController<AnyView>?
  private var badgeView: UIView?
  private var badgeLabel: UILabel?
  private var touchBlockingOverlay: UIView?
  private var isEnabled: Bool = true
  private var isInteractive: Bool = true
  private var currentButtonStyle: String = "automatic"
  private var usesSwiftUI: Bool = false
  /// What VoiceOver reads for the button (`CNButton.semanticLabel`). Nil keeps
  /// the default: the title, or the SF Symbol's own name for icon-only buttons.
  private var semanticLabel: String?
  /// The SwiftUI button before any accessibility label is applied, so the
  /// label can be changed or removed later.
  private var swiftUIBase: AnyView?
  /// Set while a modal is above the button: the SwiftUI glass stops being
  /// interactive (#124).
  private let glassBlock = CNGlassModalBlock()
  private var makeRound: Bool = false
  // Issue #40: optional label-style overrides applied via attributedTitle.
  private var labelFontFamily: String? = nil
  private var labelFontSize: CGFloat? = nil
  private var labelColor: UIColor? = nil
  /// The label colour on light and on dark glass (#153); either one takes
  /// the place of [labelColor] in that appearance.
  private var labelColorLight: UIColor? = nil
  private var labelColorDark: UIColor? = nil
  /// `CNButtonConfig.appearance` (#187): "light" or "dark" fixes the look,
  /// nil follows the app's brightness ([isDark]).
  private var appearance: String? = nil
  private var isDark: Bool = false
  private var labelFontWeight: Int? = nil  // Flutter FontWeight.value (0..8)
  /// `CNButtonConfig.padding`, by side; nil keeps the style's own inset.
  /// The vertical ones apply to a button with a title (#154).
  private var horizontalPadding: CGFloat? = nil
  /// `CNButtonConfig.contentPadding`: the insets on every side, zeros
  /// included, in place of the padding (#169).
  private var exactInsets: NSDirectionalEdgeInsets? = nil
  private var verticalPaddingTop: CGFloat? = nil
  private var verticalPaddingBottom: CGFloat? = nil
  private var hasTitle = false
  /// The style's own content insets, from its fresh configuration.
  private var styleInsets: NSDirectionalEdgeInsets? = nil
  /// While Flutter animates the width (`animateSizeChanges`), the leading and
  /// trailing insets give way so a new title that is wider than the view
  /// shows whole, not truncated, until the view reaches its width (#154).
  private var keepsTitleWhole = false
  private var titleSqueeze: CGFloat = 0
  /// Changes held until the view has a given size: a new title with the size
  /// it needs, or the first appearance at the measured size (#154).
  private var sizeActions: [(id: Int, width: CGFloat?, height: CGFloat?, run: () -> Void)] = []
  private var nextSizeActionId = 0

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    self.channel = FlutterMethodChannel(name: "CupertinoNativeButton_\(viewId)", binaryMessenger: messenger)
    self.container = CNLayoutReportingView(frame: frame)
    self.button = UIButton(type: .system)

    var title: String? = nil
    var iconName: String? = nil
    var customIconBytes: Data? = nil
    var assetPath: String? = nil
    var imageData: Data? = nil
    var imageFormat: String? = nil
    var iconSize: CGFloat? = nil
    var iconWeight: String? = nil
    var iconColor: UIColor? = nil
    var makeRound: Bool = false
    var isDark: Bool = false
    var tint: UIColor? = nil
    var buttonStyle: String = "automatic"
    var enabled: Bool = true
    var iconMode: String? = nil
    var iconPalette: [NSNumber] = []
    var iconScale: CGFloat = UIScreen.main.scale
    var imagePlacement: String = "leading"
    var imagePadding: CGFloat? = nil
    var paddingTop: CGFloat? = nil
    var paddingBottom: CGFloat? = nil
    var paddingLeft: CGFloat? = nil
    var paddingRight: CGFloat? = nil
    var paddingHorizontal: CGFloat? = nil
    var paddingVertical: CGFloat? = nil
    var borderRadius: CGFloat? = nil
    var minHeight: CGFloat? = nil
    var glassEffectUnionId: String? = nil
    var glassEffectId: String? = nil
    var glassEffectInteractive: Bool = false
    var badgeCount: Int? = nil
    var interaction: Bool = true
    var hiddenUntilSized = false

    if let dict = args as? [String: Any] {
      if let t = dict["buttonTitle"] as? String { title = t }
      if let data = dict["buttonCustomIconBytes"] as? FlutterStandardTypedData {
        customIconBytes = data.data
      }
      if let ap = dict["buttonAssetPath"] as? String { assetPath = ap }
      if let data = dict["buttonImageData"] as? FlutterStandardTypedData {
        imageData = data.data
      }
      if let f = dict["buttonImageFormat"] as? String { imageFormat = f }
      if let s = dict["buttonIconName"] as? String { iconName = s }
      if let s = dict["buttonIconSize"] as? NSNumber { iconSize = CGFloat(truncating: s) }
      if let w = dict["buttonIconWeight"] as? String { iconWeight = w }
      if let c = dict["buttonIconColor"] as? NSNumber { iconColor = Self.colorFromARGB(c.intValue) }
      if let r = dict["round"] as? NSNumber {
        makeRound = r.boolValue
        self.makeRound = makeRound
      }
      if let v = dict["isDark"] as? NSNumber { isDark = v.boolValue }
      self.appearance = dict["appearance"] as? String
      if let style = dict["style"] as? [String: Any], let n = style["tint"] as? NSNumber { tint = Self.colorFromARGB(n.intValue) }
      if let bs = dict["buttonStyle"] as? String { buttonStyle = bs }
      if let e = dict["enabled"] as? NSNumber { enabled = e.boolValue }
      if let m = dict["buttonIconRenderingMode"] as? String { iconMode = m }
      if let pal = dict["buttonIconPaletteColors"] as? [NSNumber] { iconPalette = pal }
      if let ip = dict["imagePlacement"] as? String { imagePlacement = ip }
      if let ip = dict["imagePadding"] as? NSNumber { imagePadding = CGFloat(truncating: ip) }
      exactInsets = Self.readInsets(dict["contentInsets"])
      if let pt = dict["paddingTop"] as? NSNumber { paddingTop = CGFloat(truncating: pt) }
      if let pb = dict["paddingBottom"] as? NSNumber { paddingBottom = CGFloat(truncating: pb) }
      if let pl = dict["paddingLeft"] as? NSNumber { paddingLeft = CGFloat(truncating: pl) }
      if let pr = dict["paddingRight"] as? NSNumber { paddingRight = CGFloat(truncating: pr) }
      if let ph = dict["paddingHorizontal"] as? NSNumber { paddingHorizontal = CGFloat(truncating: ph) }
      if let pv = dict["paddingVertical"] as? NSNumber { paddingVertical = CGFloat(truncating: pv) }
      if let br = dict["borderRadius"] as? NSNumber { borderRadius = CGFloat(truncating: br) }
      if let mh = dict["minHeight"] as? NSNumber { minHeight = CGFloat(truncating: mh) }
      if let gueId = dict["glassEffectUnionId"] as? String { glassEffectUnionId = gueId }
      if let geId = dict["glassEffectId"] as? String { glassEffectId = geId }
      if let geInteractive = dict["glassEffectInteractive"] as? NSNumber { glassEffectInteractive = geInteractive.boolValue }
      if let bc = dict["badgeCount"] as? NSNumber { badgeCount = bc.intValue }
      if let inter = dict["interaction"] as? NSNumber { interaction = inter.boolValue }
      if let label = dict["semanticLabel"] as? String, !label.isEmpty { semanticLabel = label }
      // Issue #40: label style overrides
      if let f = dict["labelFontFamily"] as? String, !f.isEmpty { self.labelFontFamily = f }
      if let s = dict["labelFontSize"] as? NSNumber, s.doubleValue > 0 { self.labelFontSize = CGFloat(truncating: s) }
      if let c = dict["labelColor"] as? NSNumber { self.labelColor = Self.colorFromARGB(c.intValue) }
      if let c = dict["labelColorLight"] as? NSNumber { self.labelColorLight = Self.colorFromARGB(c.intValue) }
      if let c = dict["labelColorDark"] as? NSNumber { self.labelColorDark = Self.colorFromARGB(c.intValue) }
      if let w = dict["labelFontWeight"] as? NSNumber { self.labelFontWeight = w.intValue }
      hiddenUntilSized = (dict["hiddenUntilSized"] as? NSNumber)?.boolValue ?? false
      self.keepsTitleWhole = (dict["keepsTitleWhole"] as? NSNumber)?.boolValue ?? false
    }

    super.init()

    self.isInteractive = interaction
    container.backgroundColor = .clear
    container.onLayout = { [weak self] in
      self?.fitTitleToWidth()
      self?.runDueSizeActions()
    }
    self.isDark = isDark
    applyInterfaceStyle()

    // Create final image first (needed for both SwiftUI and UIKit paths)
    var finalImage: UIImage? = nil
    // Priority: imageAsset > customIconBytes > SF Symbol
    
    // Handle imageAsset (highest priority)
    if let path = assetPath, !path.isEmpty {
      let detectedFormat = ImageUtils.detectImageFormat(assetPath: path, providedFormat: imageFormat)
      let iconColorARGB: Int? = iconColor != nil ? ImageUtils.colorToARGB(iconColor!) : nil
      
      // Use utility function to load and optionally tint image
      if let argb = iconColorARGB, #available(iOS 13.0, *) {
        finalImage = ImageUtils.loadAndTintImage(
          from: path,
          iconSize: iconSize,
          iconColor: argb,
          providedFormat: imageFormat,
          scale: iconScale
        )
      } else {
        let size: CGSize? = iconSize != nil ? CGSize(width: iconSize!, height: iconSize!) : nil
        finalImage = ImageUtils.loadFlutterAsset(path, size: size, format: detectedFormat, scale: iconScale)
      }
      
      // If no color but size is specified, scale the image
      if finalImage != nil, iconColor == nil, let iconSize = iconSize {
        let targetSize = CGSize(width: iconSize, height: iconSize)
        if finalImage!.size != targetSize {
          finalImage = ImageUtils.scaleImage(finalImage!, to: targetSize, scale: iconScale)
        }
      }
      // No explicit color: render single-colour artwork as a template so the
      // control's tint — and Liquid Glass's automatic foreground adaptation —
      // applies. Multi-colour artwork is left alone; templating would flatten
      // it to a silhouette.
      if iconColor == nil {
        finalImage = ImageUtils.templatedIfMonochrome(finalImage)
      }
    } else if let data = imageData {
      let format = imageFormat
      let iconColorARGB: Int? = iconColor != nil ? ImageUtils.colorToARGB(iconColor!) : nil
      
      // Use utility function to create and optionally tint image
      if let argb = iconColorARGB, #available(iOS 13.0, *) {
        finalImage = ImageUtils.createAndTintImage(
          from: data,
          iconSize: iconSize,
          iconColor: argb,
          providedFormat: format,
          scale: iconScale
        )
      } else {
        let size: CGSize? = iconSize != nil ? CGSize(width: iconSize!, height: iconSize!) : nil
        finalImage = ImageUtils.createImageFromData(data, format: format, size: size, scale: iconScale)
      }
      // No explicit color: render single-colour artwork as a template so the
      // control's tint — and Liquid Glass's automatic foreground adaptation —
      // applies. Multi-colour artwork is left alone; templating would flatten
      // it to a silhouette.
      if iconColor == nil {
        finalImage = ImageUtils.templatedIfMonochrome(finalImage)
      }
    }
    
    // Handle custom icon bytes (medium priority)
    if finalImage == nil, let data = customIconBytes, var image = UIImage(data: data, scale: iconScale) {
      // Apply template rendering mode for tinting
      image = image.withRenderingMode(.alwaysTemplate)
      finalImage = image
    }
    
    // Handle SF Symbol (lowest priority)
    if finalImage == nil, let name = iconName, var image = UIImage(systemName: name) {
      if let sz = iconSize { image = image.applyingSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: sz)) ?? image }
      image = CNSymbolWeight.apply(iconWeight, to: image) ?? image
      if let mode = iconMode {
        switch mode {
        case "hierarchical":
          if #available(iOS 15.0, *), let col = iconColor {
            let cfg = UIImage.SymbolConfiguration(hierarchicalColor: col)
            image = image.applyingSymbolConfiguration(cfg) ?? image
          }
        case "palette":
          if #available(iOS 15.0, *), !iconPalette.isEmpty {
            let cols = iconPalette.map { Self.colorFromARGB($0.intValue) }
            let cfg = UIImage.SymbolConfiguration(paletteColors: cols)
            image = image.applyingSymbolConfiguration(cfg) ?? image
          }
        case "multicolor":
          if #available(iOS 15.0, *) {
            let cfg = UIImage.SymbolConfiguration.preferringMulticolor()
            image = image.applyingSymbolConfiguration(cfg) ?? image
          }
        case "monochrome":
          if let col = iconColor, #available(iOS 13.0, *) {
            image = image.withTintColor(col, renderingMode: .alwaysOriginal)
          }
        default:
          break
        }
      } else if let col = iconColor, #available(iOS 13.0, *) {
        image = image.withTintColor(col, renderingMode: .alwaysOriginal)
      }
      finalImage = image
    }
    
    // Check if we should use SwiftUI for full glass effect support
    if #available(iOS 26.0, *), (glassEffectUnionId != nil || glassEffectId != nil) {
      usesSwiftUI = true
      setupSwiftUIButton(
        title: title,
        iconName: iconName,
        iconImage: finalImage,
        iconSize: iconSize ?? 20,
        iconColor: iconColor,
        tint: tint,
        isRound: makeRound,
        style: buttonStyle,
        enabled: enabled,
        interaction: interaction,
        glassEffectUnionId: glassEffectUnionId,
        glassEffectId: glassEffectId,
        glassEffectInteractive: glassEffectInteractive,
        borderRadius: borderRadius,
        paddingTop: paddingTop,
        paddingBottom: paddingBottom,
        paddingLeft: paddingLeft,
        paddingRight: paddingRight,
        paddingHorizontal: paddingHorizontal,
        paddingVertical: paddingVertical,
        minHeight: minHeight,
        spacing: imagePadding,
        badgeCount: badgeCount
      )
    } else {
      // Use UIKit button for standard implementation
      let uiButton = UIButton(type: .system)
      self.button = uiButton
      
      uiButton.translatesAutoresizingMaskIntoConstraints = false
      if let t = tint { uiButton.tintColor = t }
      else if #available(iOS 13.0, *) { uiButton.tintColor = .label }

      container.addSubview(uiButton)
      NSLayoutConstraint.activate([
        uiButton.leadingAnchor.constraint(equalTo: container.leadingAnchor),
        uiButton.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        uiButton.topAnchor.constraint(equalTo: container.topAnchor),
        uiButton.bottomAnchor.constraint(equalTo: container.bottomAnchor),
      ])
      
      if hiddenUntilSized { uiButton.alpha = 0 }
      self.hasTitle = title != nil
      self.verticalPaddingTop = paddingTop ?? paddingVertical
      self.verticalPaddingBottom = paddingBottom ?? paddingVertical
      applyButtonStyle(buttonStyle: buttonStyle, round: makeRound)
      currentButtonStyle = buttonStyle
      uiButton.isEnabled = enabled
      isEnabled = enabled
      
    // Calculate horizontal padding from individual padding values
    let calculatedHorizontalPadding: CGFloat? = {
      if let ph = paddingHorizontal {
        return ph
      } else if let pl = paddingLeft, let pr = paddingRight, pl == pr {
        return pl
      } else if let pl = paddingLeft {
        return pl
      } else if let pr = paddingRight {
        return pr
      }
      return nil
    }()
    
    setButtonContent(
      title: title,
      image: finalImage,
      iconOnly: (title == nil),
      imagePlacement: imagePlacement,
      imagePadding: imagePadding,
      horizontalPadding: calculatedHorizontalPadding
    )

    // Default system highlight/pressed behavior
      uiButton.addTarget(self, action: #selector(onPressed(_:)), for: .touchUpInside)
      uiButton.adjustsImageWhenHighlighted = true
      
      // Force layout update for proper first-time rendering
      // Similar to TabBar fix - ensures button is properly laid out before display
      DispatchQueue.main.async { [weak self, weak uiButton] in
        guard let self = self, let uiButton = uiButton else { return }
        self.container.setNeedsLayout()
        self.container.layoutIfNeeded()
        uiButton.setNeedsLayout()
        uiButton.layoutIfNeeded()
        // Force another update cycle for proper rendering
        DispatchQueue.main.async { [weak uiButton] in
          guard let uiButton = uiButton else { return }
          uiButton.setNeedsDisplay()
          uiButton.setNeedsLayout()
          uiButton.layoutIfNeeded()
        }
      }
    }

    // Add badge if badgeCount is provided
    if let count = badgeCount, count > 0 {
      addBadge(count: count)
    }

    // Add touch blocking overlay if not interactive
    updateTouchBlockingOverlay()

    applySemanticLabel()

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(nil); return }
      switch call.method {
      case "setSemanticLabel":
        let label = (call.arguments as? [String: Any])?["label"] as? String
        self.semanticLabel = (label?.isEmpty ?? true) ? nil : label
        self.applySemanticLabel()
        result(nil)
      case "setInteractive":
        if let args = call.arguments as? [String: Any],
           let interactive = (args["interactive"] as? NSNumber)?.boolValue {
          self._cnSetInteractive(self.container, interactive)
          self._cnSetInteractive(self.hostingController?.view, interactive)
          self._cnSetInteractive(self.button, interactive)
          if self.glassBlock.blocked == interactive { self.glassBlock.blocked = !interactive }
        }
        result(nil)
      case "setTransitioning":
        // Issue #29: apply halo-containment clipping ONLY while the
        // enclosing route is animating. At rest the container is
        // unclipped so `UIButton.Configuration.glass()` can render its
        // full capsule (and stretch with a bounded parent frame); during
        // forward/reverse route animation we clip + suppress shadows so
        // the liquid-glass halo can't bleed outside the platform view's
        // bounds on the outgoing/incoming page snapshot.
        let active = ((call.arguments as? [String: Any])?["active"] as? NSNumber)?.boolValue ?? false
        self.applyTransitionContainment(active)
        CNHaloMask.apply(self.container, arguments: call.arguments)
        result(nil)
      case "measureTitle":
        // The size the button would take with this title, without showing
        // it, so Flutter can lay out the new size first (#154).
        let t = (call.arguments as? [String: Any])?["title"] as? String
        // A SwiftUI button reports the same estimate as getIntrinsicSize.
        let size = self.usesSwiftUI ? CGSize(width: 80, height: 32) : self.measuredSize(title: t)
        result(["width": Double(size.width), "height": Double(size.height)])
      case "reveal":
        let args = call.arguments as? [String: Any]
        self.whenSize(Self.cgFloat(args?["atWidth"]), Self.cgFloat(args?["atHeight"])) { [weak self] in
          self?.button?.alpha = 1
          self?.hostingController?.view.alpha = 1
          result(nil)
        }
      case "getIntrinsicSize":
        if usesSwiftUI {
          // For SwiftUI buttons, return estimated size
          // In a real implementation, you might want to measure the actual SwiftUI view
          result(["width": 80.0, "height": 32.0])
        } else if self.button != nil {
          let size = self.ownSize()
          result(["width": Double(size.width), "height": Double(size.height)])
        } else {
          result(["width": 80.0, "height": 32.0])
        }
      case "setStyle":
        if let args = call.arguments as? [String: Any] {
          if usesSwiftUI {
            // For SwiftUI buttons, style changes would require recreating the view
            // This is a limitation - in a production app, you might want to handle this differently
            result(nil)
          } else if let button = self.button {
          if let n = args["tint"] as? NSNumber {
              button.tintColor = Self.colorFromARGB(n.intValue)
            // Re-apply style so configuration picks up new base colors
              self.applyButtonStyle(buttonStyle: self.currentButtonStyle, round: self.makeRound)
          } else if (args["clearTint"] as? NSNumber)?.boolValue == true {
              // Back to the colour of a button created without a tint.
              if #available(iOS 13.0, *) { button.tintColor = .label } else { button.tintColor = nil }
              self.applyButtonStyle(buttonStyle: self.currentButtonStyle, round: self.makeRound)
          }
          if let bs = args["buttonStyle"] as? String {
            self.currentButtonStyle = bs
              self.applyButtonStyle(buttonStyle: bs, round: self.makeRound)
            }
          }
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing style", details: nil)) }
      case "setEnabled":
        if let args = call.arguments as? [String: Any], let e = args["enabled"] as? NSNumber {
          self.isEnabled = e.boolValue
          if !usesSwiftUI, let button = self.button {
            button.isEnabled = self.isEnabled
          }
          // For SwiftUI buttons, disabled state is handled by the view itself
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing enabled", details: nil)) }
      case "setPressed":
        if let args = call.arguments as? [String: Any], let p = args["pressed"] as? NSNumber {
          if !usesSwiftUI, let button = self.button {
            button.isHighlighted = p.boolValue
          }
          // For SwiftUI buttons, pressed state is handled by the view itself
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing pressed", details: nil)) }
      case "setButtonTitle":
        if let args = call.arguments as? [String: Any], let t = args["title"] as? String {
          if let keep = args["keepsTitleWhole"] as? NSNumber { self.keepsTitleWhole = keep.boolValue }
          // With `atWidth` / `atHeight`, in the layout pass that gives the
          // view that size: set before it, a wider title was drawn for a
          // frame at the old width, truncated (#154).
          self.whenSize(Self.cgFloat(args["atWidth"]), Self.cgFloat(args["atHeight"])) { [weak self] in
            guard let self = self else { result(nil); return }
            self.hasTitle = true
            self.setButtonContent(title: t, image: nil, iconOnly: false, imagePlacement: nil, imagePadding: nil, horizontalPadding: nil)
            self.fitTitleToWidth()
            result(nil)
          }
        } else { result(FlutterError(code: "bad_args", message: "Missing title", details: nil)) }
      case "setLabelStyle":
        // Issue #40 runtime label-style sync. Flutter sends the new
        // values plus explicit "clear*" markers so we can reset
        // overrides that were removed.
        if let args = call.arguments as? [String: Any] {
          if (args["clearFontFamily"] as? NSNumber)?.boolValue == true {
            self.labelFontFamily = nil
          }
          if let f = args["labelFontFamily"] as? String, !f.isEmpty {
            self.labelFontFamily = f
          }
          if (args["clearFontSize"] as? NSNumber)?.boolValue == true {
            self.labelFontSize = nil
          }
          if let s = args["labelFontSize"] as? NSNumber, s.doubleValue > 0 {
            self.labelFontSize = CGFloat(truncating: s)
          }
          if (args["clearLabelColor"] as? NSNumber)?.boolValue == true {
            self.labelColor = nil
          }
          if let c = args["labelColor"] as? NSNumber {
            self.labelColor = Self.colorFromARGB(c.intValue)
          }
          if (args["clearLabelColorLight"] as? NSNumber)?.boolValue == true {
            self.labelColorLight = nil
          }
          if let c = args["labelColorLight"] as? NSNumber {
            self.labelColorLight = Self.colorFromARGB(c.intValue)
          }
          if (args["clearLabelColorDark"] as? NSNumber)?.boolValue == true {
            self.labelColorDark = nil
          }
          if let c = args["labelColorDark"] as? NSNumber {
            self.labelColorDark = Self.colorFromARGB(c.intValue)
          }
          if (args["clearFontWeight"] as? NSNumber)?.boolValue == true {
            self.labelFontWeight = nil
          }
          if let w = args["labelFontWeight"] as? NSNumber {
            self.labelFontWeight = w.intValue
          }
          // Re-apply via the existing config path.
          if #available(iOS 15.0, *), let button = self.button, !usesSwiftUI,
             var cfg = button.configuration {
            cfg.titleTextAttributesTransformer = self.makeTitleTextAttributesTransformer()
            button.configuration = cfg
          }
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing label style args", details: nil)) }
      case "setButtonIcon":
        if let args = call.arguments as? [String: Any] {
          var image: UIImage? = nil
          let size = CGSize(width: args["buttonIconSize"] as? CGFloat ?? 20, height: args["buttonIconSize"] as? CGFloat ?? 20)
          
          // Tracks whether `image` came from an imageAsset, so the template
          // pass below can't reach SF Symbols — templating one would flatten
          // a `multicolor`/`palette` symbol to a single colour.
          var imageIsAsset = false

          // Priority: imageAsset > customIconBytes > SF Symbol
          // Handle imageAsset properties first
          if let assetPath = args["buttonAssetPath"] as? String, !assetPath.isEmpty {
            imageIsAsset = true
            let format = args["buttonImageFormat"] as? String
            let iconColorARGB = (args["buttonIconColor"] as? NSNumber)?.intValue
            
            // Use utility function to load and optionally tint image
            if let argb = iconColorARGB, #available(iOS 13.0, *) {
              image = ImageUtils.loadAndTintImage(
                from: assetPath,
                iconSize: size.width,
                iconColor: argb,
                providedFormat: format,
                scale: UIScreen.main.scale
              )
            } else {
              image = ImageUtils.loadFlutterAsset(assetPath, size: size, format: format, scale: UIScreen.main.scale)
            }
            
            // If no color but size is specified, scale the image
            if image != nil, iconColorARGB == nil, image!.size != size {
              image = ImageUtils.scaleImage(image!, to: size, scale: UIScreen.main.scale)
            }
          } else if let imageData = args["buttonImageData"] as? FlutterStandardTypedData {
            imageIsAsset = true
            let format = args["buttonImageFormat"] as? String
            let iconColorARGB = (args["buttonIconColor"] as? NSNumber)?.intValue

            // Use utility function to create and optionally tint image
            if let argb = iconColorARGB, #available(iOS 13.0, *) {
              image = ImageUtils.createAndTintImage(
                from: imageData.data,
                iconSize: size.width,
                iconColor: argb,
                providedFormat: format,
                scale: UIScreen.main.scale
              )
            } else {
              image = ImageUtils.createImageFromData(imageData.data, format: format, size: size, scale: UIScreen.main.scale)
            }
          } else if let customIconBytes = args["buttonCustomIconBytes"] as? FlutterStandardTypedData {
            image = UIImage(data: customIconBytes.data, scale: UIScreen.main.scale)?.withRenderingMode(.alwaysTemplate)
          } else if let name = args["buttonIconName"] as? String {
            image = UIImage(systemName: name)
          }
          
          // No explicit color: render single-colour artwork as a template so
          // the control's tint — and Liquid Glass's automatic foreground
          // adaptation — applies. Multi-colour artwork is left alone.
          if imageIsAsset, (args["buttonIconColor"] as? NSNumber) == nil {
            image = ImageUtils.templatedIfMonochrome(image)
          }

          // Apply size and styling if image was found
          if let img = image {
            if let s = args["buttonIconSize"] as? NSNumber {
              image = img.applyingSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: CGFloat(truncating: s))) ?? img
            }
            image = CNSymbolWeight.apply(args["buttonIconWeight"], to: image)
            if let mode = args["buttonIconRenderingMode"] as? String, let img0 = image {
              var img = img0
              switch mode {
              case "hierarchical":
                if #available(iOS 15.0, *), let c = args["buttonIconColor"] as? NSNumber {
                  let cfg = UIImage.SymbolConfiguration(hierarchicalColor: Self.colorFromARGB(c.intValue))
                  image = img.applyingSymbolConfiguration(cfg) ?? img
                }
              case "palette":
                if #available(iOS 15.0, *), let pal = args["buttonIconPaletteColors"] as? [NSNumber] {
                  let cols = pal.map { Self.colorFromARGB($0.intValue) }
                  let cfg = UIImage.SymbolConfiguration(paletteColors: cols)
                  image = img.applyingSymbolConfiguration(cfg) ?? img
                }
              case "multicolor":
                if #available(iOS 15.0, *) {
                  let cfg = UIImage.SymbolConfiguration.preferringMulticolor()
                  image = img.applyingSymbolConfiguration(cfg) ?? img
                }
              case "monochrome":
                if let c = args["buttonIconColor"] as? NSNumber, #available(iOS 13.0, *) {
                  image = img.withTintColor(Self.colorFromARGB(c.intValue), renderingMode: .alwaysOriginal)
                }
              default:
                break
              }
            } else if let c = args["buttonIconColor"] as? NSNumber, let img = image, #available(iOS 13.0, *) {
              image = img.withTintColor(Self.colorFromARGB(c.intValue), renderingMode: .alwaysOriginal)
            }
          }
          
          self.setButtonContent(title: nil, image: image, iconOnly: true, imagePlacement: nil, imagePadding: nil, horizontalPadding: nil)
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing icon args", details: nil)) }
      case "setBrightness":
        if let args = call.arguments as? [String: Any], let isDark = (args["isDark"] as? NSNumber)?.boolValue {
          self.isDark = isDark
          // Sent with the brightness since #187; an older caller sends none.
          if args.keys.contains("appearance") {
            let a = args["appearance"] as? String
            self.appearance = (a == "light" || a == "dark") ? a : nil
          }
          self.applyInterfaceStyle()
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing isDark", details: nil)) }
      case "setImagePlacement":
        if let args = call.arguments as? [String: Any], let placement = args["placement"] as? String {
          if !usesSwiftUI, let button = self.button, #available(iOS 15.0, *) {
            var cfg = button.configuration ?? .plain()
            switch placement {
            case "leading": cfg.imagePlacement = .leading
            case "trailing": cfg.imagePlacement = .trailing
            case "top": cfg.imagePlacement = .top
            case "bottom": cfg.imagePlacement = .bottom
            default: cfg.imagePlacement = .leading
            }
            button.configuration = cfg
          }
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing placement", details: nil)) }
      case "setImagePadding":
        if let args = call.arguments as? [String: Any], let padding = (args["padding"] as? NSNumber).map({ CGFloat(truncating: $0) }) {
          if !usesSwiftUI, let button = self.button, #available(iOS 15.0, *) {
            var cfg = button.configuration ?? .plain()
            cfg.imagePadding = padding
            button.configuration = cfg
          }
          result(nil)
        } else {
          // Clear padding if args is nil
          if !usesSwiftUI, let button = self.button, #available(iOS 15.0, *) {
            var cfg = button.configuration ?? .plain()
            cfg.imagePadding = 0
            button.configuration = cfg
          }
          result(nil)
        }
      case "setContentInsets":
        self.exactInsets = Self.readInsets((call.arguments as? [String: Any])?["insets"])
        if !usesSwiftUI, let button = self.button, #available(iOS 15.0, *) {
          var cfg = button.configuration ?? .plain()
          if let style = self.styleInsets { cfg.contentInsets = style }
          self.applyInsets(&cfg)
          button.configuration = cfg
        }
        result(nil)
      case "setHorizontalPadding":
        if let args = call.arguments as? [String: Any], let padding = (args["padding"] as? NSNumber).map({ CGFloat(truncating: $0) }) {
          if !usesSwiftUI, let button = self.button {
            self.horizontalPadding = padding
            if #available(iOS 15.0, *) {
              var cfg = button.configuration ?? .plain()
              self.applyInsets(&cfg)
              button.configuration = cfg
            } else {
              button.contentEdgeInsets = UIEdgeInsets(top: 0, left: padding, bottom: 0, right: padding)
            }
          }
          result(nil)
        } else {
          // Clear padding if args is nil
          if !usesSwiftUI, let button = self.button {
            self.horizontalPadding = 0
            if #available(iOS 15.0, *) {
              var cfg = button.configuration ?? .plain()
              self.applyInsets(&cfg)
              button.configuration = cfg
            } else {
              button.contentEdgeInsets = .zero
            }
          }
          result(nil)
        }
      case "setBadgeCount":
        if let args = call.arguments as? [String: Any] {
          if let count = args["badgeCount"] as? NSNumber {
            let intCount = count.intValue
            if intCount > 0 {
              self.addBadge(count: intCount)
            } else {
              self.removeBadge()
            }
          } else {
            self.removeBadge()
          }
          result(nil)
        } else {
          self.removeBadge()
          result(nil)
        }
      case "setInteraction":
        if let args = call.arguments as? [String: Any], let inter = args["interaction"] as? NSNumber {
          self.isInteractive = inter.boolValue
          self.updateTouchBlockingOverlay()
          result(nil)
        } else { result(FlutterError(code: "bad_args", message: "Missing interaction", details: nil)) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { container }

  /// Turns this view's touches on or off. Not its subviews: turning them
  /// back on would also turn on the ones UIKit keeps off, such as a button's
  /// label and image, which would then take its taps (#124).
  private func _cnSetInteractive(_ view: UIView?, _ interactive: Bool) {
    view?.isUserInteractionEnabled = interactive
  }

  /// The light or dark look: the app's brightness, or the one fixed by
  /// `CNButtonConfig.appearance` (#187), as for a `LiquidGlassContainer`
  /// (#165). The glass and the default label take it from the container.
  /// On iOS 26 the system still switches glass under about 65 pt by itself
  /// over near-black or near-white content, whatever this trait.
  private func applyInterfaceStyle() {
    switch appearance {
    case "light": container.overrideUserInterfaceStyle = .light
    case "dark": container.overrideUserInterfaceStyle = .dark
    default: container.overrideUserInterfaceStyle = isDark ? .dark : .light
    }
  }

  /// Issue #40: build a title-text-attributes transformer that applies
  /// the configured `labelFontFamily` / `labelFontSize` /
  /// `labelFontWeight` / `labelColor` to whatever attributes UIKit
  /// would otherwise use for the button's title.
  ///
  /// Uses `AttributeContainer`'s direct `.font` / `.foregroundColor`
  /// properties (the modern UIKit SDK signature for this transformer).
  @available(iOS 15.0, *)
  private func makeTitleTextAttributesTransformer() -> UIConfigurationTextAttributesTransformer {
    let family = self.labelFontFamily
    let size = self.labelFontSize
    let weight = self.labelFontWeight
    let color = self.labelColor
    let light = self.labelColorLight
    let dark = self.labelColorDark
    return UIConfigurationTextAttributesTransformer { incoming in
      var outgoing = incoming
      let baseFont = incoming.font ?? UIFont.preferredFont(forTextStyle: .body)
      let pointSize = size ?? baseFont.pointSize
      let uiWeight = Self.uiFontWeight(fromFlutterValue: weight)
      let resolvedFont: UIFont
      // A pubspec font is registered with UIKit the first time, and the
      // weight picks the family's nearest face (#142).
      if let f = family, let font = CNFontResolver.font(family: f, size: pointSize, weight: uiWeight) {
        resolvedFont = font
      } else if let w = uiWeight {
        resolvedFont = UIFont.systemFont(ofSize: pointSize, weight: w)
      } else {
        resolvedFont = baseFont.withSize(pointSize)
      }
      outgoing.font = resolvedFont
      if light != nil || dark != nil {
        // A dynamic colour: Liquid Glass gives its content the light or dark
        // appearance that suits what is behind it, as it does for the
        // default label, so each side follows the glass (#153). A side
        // without its own colour keeps `labelColor`, else the style's.
        let fallback = color ?? incoming.foregroundColor ?? .label
        outgoing.foregroundColor = UIColor { traits in
          let side = traits.userInterfaceStyle == .dark ? dark : light
          return side ?? fallback.resolvedColor(with: traits)
        }
      } else if let color = color {
        outgoing.foregroundColor = color
      }
      return outgoing
    }
  }

  /// Maps Flutter's `FontWeight.value` (100–900, which Dart sends) to
  /// UIKit's `UIFont.Weight`; the 0–8 index is accepted too. Returns nil when
  /// the input is nil.
  private static func uiFontWeight(fromFlutterValue value: Int?) -> UIFont.Weight? {
    guard var v = value else { return nil }
    if v >= 100 { v = min(max((v + 50) / 100 - 1, 0), 8) }
    switch v {
    case 0: return .ultraLight  // w100
    case 1: return .thin        // w200
    case 2: return .light       // w300
    case 3: return .regular     // w400
    case 4: return .medium      // w500
    case 5: return .semibold    // w600
    case 6: return .bold        // w700
    case 7: return .heavy       // w800
    case 8: return .black       // w900
    default: return nil
    }
  }

  /// Toggle Issue #29 halo containment based on whether the enclosing
  /// Flutter route is currently animating. See the `setTransitioning`
  /// method call handler for rationale.
  private func applyTransitionContainment(_ active: Bool) {
    if active {
      container.isOpaque = false
      container.clipsToBounds = true
      container.layer.backgroundColor = UIColor.clear.cgColor
      container.layer.shadowOpacity = 0
      if let btn = self.button {
        btn.clipsToBounds = true
        btn.layer.shadowOpacity = 0
        btn.layer.backgroundColor = UIColor.clear.cgColor
        btn.backgroundColor = .clear
      }
      if let hv = self.hostingController?.view {
        hv.clipsToBounds = true
        hv.isOpaque = false
        hv.layer.backgroundColor = UIColor.clear.cgColor
        hv.layer.shadowOpacity = 0
      }
    } else {
      container.clipsToBounds = false
      if let btn = self.button {
        btn.clipsToBounds = false
      }
      if let hv = self.hostingController?.view {
        hv.clipsToBounds = false
      }
    }
  }

  /// Applies [semanticLabel] to whichever button is in use; nil restores the
  /// default label.
  private func applySemanticLabel() {
    if usesSwiftUI, let base = swiftUIBase, let hosting = hostingController {
      if let label = semanticLabel {
        hosting.rootView = AnyView(base.accessibilityLabel(Text(label)))
      } else {
        hosting.rootView = base
      }
    } else {
      button?.accessibilityLabel = semanticLabel
    }
  }

  @available(iOS 26.0, *)
  private func setupSwiftUIButton(
    title: String?,
    iconName: String?,
    iconImage: UIImage?,
    iconSize: CGFloat,
    iconColor: UIColor?,
    tint: UIColor?,
    isRound: Bool,
    style: String,
    enabled: Bool,
    interaction: Bool,
    glassEffectUnionId: String?,
    glassEffectId: String?,
    glassEffectInteractive: Bool,
    borderRadius: CGFloat?,
    paddingTop: CGFloat?,
    paddingBottom: CGFloat?,
    paddingLeft: CGFloat?,
    paddingRight: CGFloat?,
    paddingHorizontal: CGFloat?,
    paddingVertical: CGFloat?,
    minHeight: CGFloat?,
    spacing: CGFloat?,
    badgeCount: Int?
  ) {
    // Create GlassButtonConfig with provided values or defaults
    let config = GlassButtonConfig(
      borderRadius: borderRadius,
      top: paddingTop,
      bottom: paddingBottom,
      left: paddingLeft,
      right: paddingRight,
      horizontal: paddingHorizontal,
      vertical: paddingVertical,
      minHeight: minHeight ?? 44.0,
      spacing: spacing ?? 8.0
    )
    
    // Create a wrapper view that provides a namespace for the button
    struct ButtonWrapperView: View {
      @Namespace private var namespace

      let title: String?
      let iconName: String?
      let iconImage: UIImage?
      let iconSize: CGFloat
      let iconColor: Color?
      let tint: Color?
      let isRound: Bool
      let style: String
      let isEnabled: Bool
      let isInteractive: Bool
      let onPressed: () -> Void
      let glassEffectUnionId: String?
      let glassEffectId: String?
      let glassEffectInteractive: Bool
      let config: GlassButtonConfig
      let badgeCount: Int?
      @ObservedObject var block: CNGlassModalBlock

      var body: some View {
        GlassButtonSwiftUI(
          title: title,
          iconName: iconName,
          iconImage: iconImage,
          iconSize: iconSize,
          iconColor: iconColor,
          tint: tint,
          isRound: isRound,
          style: style,
          isEnabled: isEnabled,
          isInteractive: isInteractive && !block.blocked,
          onPressed: onPressed,
          glassEffectUnionId: glassEffectUnionId,
          glassEffectId: glassEffectId,
          glassEffectInteractive: glassEffectInteractive && !block.blocked,
          namespace: namespace,
          config: config,
          badgeCount: badgeCount
        )
      }
    }

    let swiftUIButton = ButtonWrapperView(
      title: title,
      iconName: iconName,
      iconImage: iconImage,
      iconSize: iconSize,
      iconColor: iconColor != nil ? Color(iconColor!) : nil,
      tint: tint != nil ? Color(tint!) : nil,
      isRound: isRound,
      style: style,
      isEnabled: enabled,
      isInteractive: interaction,
      onPressed: { [weak self] in
        self?.onPressed(nil)
      },
      glassEffectUnionId: glassEffectUnionId,
      glassEffectId: glassEffectId,
      glassEffectInteractive: glassEffectInteractive,
      config: config,
      badgeCount: badgeCount,
      block: glassBlock
    )
    
    let base = AnyView(swiftUIButton)
    self.swiftUIBase = base
    let hostingController = UIHostingController(rootView: base)
    hostingController.view.backgroundColor = UIColor.clear
    // Flutter places the button, so the host must not take the window's
    // safe area (#184): a button reaching into the home-indicator area (or
    // the status bar, or the keyboard) was otherwise drawn off-centre in its
    // frame, by half the overlap.
    hostingController.safeAreaRegions = []
    self.hostingController = hostingController
    
    hostingController.view.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(hostingController.view)
    NSLayoutConstraint.activate([
      hostingController.view.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      hostingController.view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      hostingController.view.topAnchor.constraint(equalTo: container.topAnchor),
      hostingController.view.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    
    // Force layout update for proper first-time rendering
    // Similar to TabBar fix - ensures SwiftUI view is properly laid out before display
    DispatchQueue.main.async { [weak self, weak hostingController] in
      guard let self = self, let hostingController = hostingController else { return }
      self.container.setNeedsLayout()
      self.container.layoutIfNeeded()
      hostingController.view.setNeedsLayout()
      hostingController.view.layoutIfNeeded()
      // Force another update cycle for proper rendering
      DispatchQueue.main.async { [weak hostingController] in
        guard let hostingController = hostingController else { return }
        hostingController.view.setNeedsDisplay()
        hostingController.view.setNeedsLayout()
        hostingController.view.layoutIfNeeded()
      }
    }
  }
  
  @objc private func onPressed(_ sender: UIButton?) {
    guard isEnabled && isInteractive else { return }
    channel.invokeMethod("pressed", arguments: nil)
  }

  // Use shared utility functions
  private static func colorFromARGB(_ argb: Int) -> UIColor {
    return ImageUtils.colorFromARGB(argb)
  }

  private func applyButtonStyle(buttonStyle: String, round: Bool) {
    guard let button = self.button, !usesSwiftUI else { return }
    
    if #available(iOS 15.0, *) {
      // Preserve current content while swapping configurations
      let previous = button.configuration
      let currentTitle = previous?.title
      let currentImage = previous?.image
      let currentSymbolCfg = previous?.preferredSymbolConfigurationForImage
      var config: UIButton.Configuration
      switch buttonStyle {
      case "plain": config = .plain()
      case "gray": config = .gray()
      case "tinted": config = .tinted()
      case "bordered": config = .bordered()
      case "borderedProminent": config = .borderedProminent()
      case "filled": config = .filled()
      case "glass":
        if #available(iOS 26.0, *) {
          config = .glass()
        } else {
          config = .tinted()
        }
      case "prominentGlass":
        if #available(iOS 26.0, *) {
          config = .prominentGlass()
        } else {
          config = .tinted()
        }
      case "clearGlass":
        if #available(iOS 26.0, *) {
          config = .clearGlass()
        } else {
          config = .tinted()
        }
      case "prominentClearGlass":
        if #available(iOS 26.0, *) {
          config = .prominentClearGlass()
        } else {
          config = .tinted()
        }
      default:
        config = .plain()
      }
      config.cornerStyle = round ? .capsule : .dynamic
      styleInsets = config.contentInsets
      // Apply theme tint to configuration in a platform-standard way
      if let tint = button.tintColor {
        switch buttonStyle {
        case "filled", "borderedProminent", "prominentGlass", "prominentClearGlass":
          // Treat prominentGlass like filled: color the background and let system pick readable foreground
          config.baseBackgroundColor = tint
          // UIKit keeps the dark label color on prominentClearGlass, which is
          // unreadable on a dark tint. Use white, as prominentGlass does.
          if buttonStyle == "prominentClearGlass" { config.baseForegroundColor = .white }
        case "tinted", "bordered", "gray", "plain", "glass", "clearGlass":
          // Foreground-only tint
          config.baseForegroundColor = tint
        default:
          break
        }
      }
      // Restore content after style swap. The label style, line break,
      // image placement and padding are kept too: a tint or style change
      // used to drop them, so the label went back to 17 pt, could wrap,
      // and lost its padding.
      config.title = currentTitle
      config.image = currentImage
      config.preferredSymbolConfigurationForImage = currentSymbolCfg
      if let previous = previous {
        config.titleLineBreakMode = previous.titleLineBreakMode
        config.imagePlacement = previous.imagePlacement
        config.imagePadding = previous.imagePadding
        config.titleTextAttributesTransformer = makeTitleTextAttributesTransformer()
      }
      applyInsets(&config)
      button.configuration = config
    } else {
      button.layer.cornerRadius = round ? 999 : 8
      button.clipsToBounds = true
      // Default background to preserve pressed/highlight behavior; custom glass handled above for iOS15+
      button.backgroundColor = .clear
      button.layer.borderWidth = 0
    }
  }

  private func setButtonContent(
    title: String?,
    image: UIImage?,
    iconOnly: Bool,
    imagePlacement: String? = nil,
    imagePadding: CGFloat? = nil,
    horizontalPadding: CGFloat? = nil
  ) {
    guard let button = self.button, !usesSwiftUI else { return }
    
    if #available(iOS 15.0, *) {
      var cfg = button.configuration ?? .plain()
      if let title = title {
        cfg.title = title
      }

      // Configure single-line text with ellipsis truncation
      cfg.titleLineBreakMode = .byTruncatingTail

      if let image = image {
        cfg.image = image
      }

      // Issue #40: apply optional label-style overrides via the
      // titleTextAttributesTransformer so font-size / family / color /
      // weight take effect on the native label.
      cfg.titleTextAttributesTransformer = makeTitleTextAttributesTransformer()

      // Apply imagePlacement
      if let placement = imagePlacement {
        switch placement {
        case "leading":
          cfg.imagePlacement = .leading
        case "trailing":
          cfg.imagePlacement = .trailing
        case "top":
          cfg.imagePlacement = .top
        case "bottom":
          cfg.imagePlacement = .bottom
        default:
          cfg.imagePlacement = .leading
        }
      }
      
      // Apply imagePadding
      if let padding = imagePadding {
        cfg.imagePadding = padding
      }
      
      // Padding: horizontal for every button, vertical with a title (#154).
      if let padding = horizontalPadding {
        self.horizontalPadding = padding
      }
      applyInsets(&cfg)

      button.configuration = cfg
    } else {
      button.setTitle(title, for: .normal)

      // Configure titleLabel to prevent text wrapping (default: single line)
      button.titleLabel?.lineBreakMode = .byTruncatingTail
      button.titleLabel?.numberOfLines = 1

      button.setImage(image, for: .normal)
      if iconOnly {
        button.contentEdgeInsets = UIEdgeInsets(top: 2, left: 2, bottom: 2, right: 2)
      } else if let padding = horizontalPadding {
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: padding, bottom: 0, right: padding)
      }
    }
  }

  /// Sets the content insets from `CNButtonConfig.padding` over the style's
  /// own, less the squeeze that keeps a title whole while the width
  /// animates. A side without padding keeps the style's inset.
  @available(iOS 15.0, *)
  private func applyInsets(_ cfg: inout UIButton.Configuration) {
    guard var insets = styleInsets else { return }
    let custom = exactInsets != nil || horizontalPadding != nil || titleSqueeze > 0 ||
      (hasTitle && (verticalPaddingTop != nil || verticalPaddingBottom != nil))
    guard custom || cfg.contentInsets != insets else { return }
    if let exact = exactInsets {
      insets = exact
    } else {
      if let h = horizontalPadding {
        insets.leading = h
        insets.trailing = h
      }
      if hasTitle {
        if let top = verticalPaddingTop { insets.top = top }
        if let bottom = verticalPaddingBottom { insets.bottom = bottom }
      }
    }
    if titleSqueeze > 0 {
      insets.leading = max(0, insets.leading - titleSqueeze)
      insets.trailing = max(0, insets.trailing - titleSqueeze)
    }
    cfg.contentInsets = insets
  }

  /// `[top, leading, bottom, trailing]` from Flutter (#169).
  private static func readInsets(_ value: Any?) -> NSDirectionalEdgeInsets? {
    guard let v = value as? [NSNumber], v.count == 4 else { return nil }
    return NSDirectionalEdgeInsets(
      top: CGFloat(truncating: v[0]), leading: CGFloat(truncating: v[1]),
      bottom: CGFloat(truncating: v[2]), trailing: CGFloat(truncating: v[3]))
  }

  /// The size the button would take with `title`, measured on a copy of
  /// its configuration.
  private func measuredSize(title: String?) -> CGSize {
    guard let button = button else { return CGSize(width: 80, height: 32) }
    guard #available(iOS 15.0, *), var cfg = button.configuration else {
      return button.intrinsicContentSize
    }
    cfg.title = title
    let squeeze = titleSqueeze
    let titled = hasTitle
    titleSqueeze = 0
    hasTitle = titled || title != nil
    applyInsets(&cfg)
    titleSqueeze = squeeze
    hasTitle = titled
    let probe = UIButton(configuration: cfg)
    probe.tintColor = button.tintColor
    if #available(iOS 17.0, *) {
      probe.traitOverrides.preferredContentSizeCategory = button.traitCollection.preferredContentSizeCategory
    }
    return probe.intrinsicContentSize
  }

  /// The button's own size, as if its insets were not squeezed.
  private func ownSize() -> CGSize {
    guard let button = button else { return CGSize(width: 80, height: 32) }
    var size = button.intrinsicContentSize
    if #available(iOS 15.0, *), titleSqueeze > 0, let cfg = button.configuration {
      var full = cfg
      let squeeze = titleSqueeze
      titleSqueeze = 0
      applyInsets(&full)
      titleSqueeze = squeeze
      size.width += (full.contentInsets.leading - cfg.contentInsets.leading) +
        (full.contentInsets.trailing - cfg.contentInsets.trailing)
    }
    return size
  }

  /// With `keepsTitleWhole`, narrows the leading and trailing insets while
  /// the view is narrower than the button needs, so the title shows whole
  /// as the width animates towards it (#154).
  private func fitTitleToWidth() {
    guard #available(iOS 15.0, *), let button = button, !usesSwiftUI,
          var cfg = button.configuration else { return }
    var squeeze: CGFloat = 0
    if keepsTitleWhole, hasTitle {
      // Measured on a copy: the button applies a new configuration lazily,
      // so its own size can still be the old title's here.
      let needed = measuredSize(title: cfg.title).width
      let width = container.bounds.width
      // Any shortfall truncates the title, even the last fraction of a
      // point before the animation ends: half of it per side, rounded up to
      // the pixel.
      if width > 0, needed > width {
        let scale = max(container.traitCollection.displayScale, 1)
        squeeze = ceil((needed - width) / 2 * scale) / scale
      }
    }
    guard abs(squeeze - titleSqueeze) > 0.01 else { return }
    titleSqueeze = squeeze
    applyInsets(&cfg)
    button.configuration = cfg
  }

  /// Runs `action` once the view has the given width and height (nil: any):
  /// now if it has, otherwise in the layout pass that resizes it, so the
  /// change and the new size reach the screen in the same frame. Runs anyway
  /// after 0.3 s, in case that size never comes.
  private func whenSize(_ width: CGFloat?, _ height: CGFloat?, _ action: @escaping () -> Void) {
    guard !hasSize(width, height) else {
      action()
      return
    }
    nextSizeActionId += 1
    let id = nextSizeActionId
    sizeActions.append((id: id, width: width, height: height, run: action))
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
      guard let self = self, let index = self.sizeActions.firstIndex(where: { $0.id == id }) else { return }
      self.runSizeActions(through: index)
    }
  }

  private func hasSize(_ width: CGFloat?, _ height: CGFloat?) -> Bool {
    let size = container.bounds.size
    // Tight: a frame even a fraction of a point narrower than the title
    // needs truncates it.
    if let w = width, abs(size.width - w) > 0.05 { return false }
    if let h = height, abs(size.height - h) > 0.05 { return false }
    return true
  }

  /// Runs the held actions up to the newest one the current size is due
  /// for, in order (an older title is set before a newer one replaces it).
  private func runDueSizeActions() {
    guard let index = sizeActions.lastIndex(where: { hasSize($0.width, $0.height) }) else { return }
    runSizeActions(through: index)
  }

  private func runSizeActions(through index: Int) {
    let due = sizeActions[0...index]
    sizeActions.removeFirst(index + 1)
    for entry in due { entry.run() }
  }

  private static func cgFloat(_ value: Any?) -> CGFloat? {
    (value as? NSNumber).map { CGFloat(truncating: $0) }
  }

  private static func createImageFromData(_ data: Data, format: String?, scale: CGFloat) -> UIImage? {
    return ImageUtils.createImageFromData(data, format: format, scale: scale)
  }

  // MARK: - Badge Management

  private func addBadge(count: Int) {
    // Remove existing badge first
    removeBadge()

    // Format badge text (show "99+" for counts > 99)
    let badgeText = count > 99 ? "99+" : "\(count)"

    // Create badge container
    let badge = UIView()
    badge.backgroundColor = .systemRed
    badge.layer.cornerRadius = 10
    badge.clipsToBounds = true
    badge.translatesAutoresizingMaskIntoConstraints = false

    // Create badge label
    let label = UILabel()
    label.text = badgeText
    label.textColor = .white
    label.font = .systemFont(ofSize: 12, weight: .semibold)
    label.textAlignment = .center
    label.translatesAutoresizingMaskIntoConstraints = false

    badge.addSubview(label)
    container.addSubview(badge)

    // Store references
    badgeView = badge
    badgeLabel = label

    // Layout constraints for label inside badge
    NSLayoutConstraint.activate([
      label.leadingAnchor.constraint(equalTo: badge.leadingAnchor, constant: 5),
      label.trailingAnchor.constraint(equalTo: badge.trailingAnchor, constant: -5),
      label.topAnchor.constraint(equalTo: badge.topAnchor, constant: 2),
      label.bottomAnchor.constraint(equalTo: badge.bottomAnchor, constant: -2),
    ])

    // Badge positioning constraints (top-right corner)
    NSLayoutConstraint.activate([
      badge.topAnchor.constraint(equalTo: container.topAnchor, constant: 0),
      badge.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: 0),
      badge.heightAnchor.constraint(equalToConstant: 20),
      badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 20),
    ])

    // Bring badge to front
    container.bringSubviewToFront(badge)
  }

  private func removeBadge() {
    badgeView?.removeFromSuperview()
    badgeView = nil
    badgeLabel = nil
  }

  // MARK: - Touch Blocking Overlay

  private func updateTouchBlockingOverlay() {
    if isInteractive {
      // Remove overlay when interactive
      removeTouchBlockingOverlay()
    } else {
      // Add overlay when non-interactive
      addTouchBlockingOverlay()
    }
  }

  private func addTouchBlockingOverlay() {
    // Remove existing overlay first
    removeTouchBlockingOverlay()

    // Create an invisible view that intercepts all touches
    let overlay = TouchBlockingView()
    overlay.backgroundColor = .clear
    overlay.translatesAutoresizingMaskIntoConstraints = false

    container.addSubview(overlay)
    touchBlockingOverlay = overlay

    // Make sure overlay covers the entire container
    NSLayoutConstraint.activate([
      overlay.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      overlay.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      overlay.topAnchor.constraint(equalTo: container.topAnchor),
      overlay.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])

    // Bring overlay to front (above everything including badge)
    container.bringSubviewToFront(overlay)
  }

  private func removeTouchBlockingOverlay() {
    touchBlockingOverlay?.removeFromSuperview()
    touchBlockingOverlay = nil
  }
}

/// A UIView subclass that intercepts and consumes all touch events
private class TouchBlockingView: UIView {
  override init(frame: CGRect) {
    super.init(frame: frame)
    // Ensure user interaction is enabled so we receive touch events
    isUserInteractionEnabled = true
    // Make this view exclusive - it will block touches from passing through
    isExclusiveTouch = true
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
    isUserInteractionEnabled = true
    isExclusiveTouch = true
  }

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    // Return self to intercept all touches in this view's bounds
    // This prevents the touch from reaching any views beneath us
    if self.point(inside: point, with: event) {
      return self
    }
    return nil
  }

  override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
    // Accept all points within our bounds
    return bounds.contains(point)
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    // Consume the touch - do nothing, don't call super
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    // Consume the touch - do nothing, don't call super
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    // Consume the touch - do nothing, don't call super
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
    // Consume the touch - do nothing, don't call super
  }

  // Also handle any gesture recognizer events that might slip through
  override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
    // Block all gesture recognizers
    return false
  }
}
