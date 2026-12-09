import Flutter
import UIKit
import SwiftUI

@available(iOS 26.0, *)
class LiquidGlassContainerPlatformView: NSObject, FlutterPlatformView {
  private let container: CNGlassContainerView
  private var hostingController: UIHostingController<LiquidGlassContainerSwiftUI>
  /// Whether the glass is interactive as configured, and whether a modal
  /// is above it (`setInteractive`). iOS 26's interactive glass plays its
  /// press from touches the views never get, so under a modal the glass is
  /// made non-interactive too (#124).
  private var configInteractive = false
  private var blocked = false
  private let channel: FlutterMethodChannel

  // Stored shape config so `applyTransitionContainment` can clip the
  // container's layer to the same rounded shape the SwiftUI glass uses.
  // Without this we clip to the rectangular layer bounds and the layer's
  // drop shadow leaks past the rounded corners — visible behind a modal
  // scrim as four square shadow nubs at the corners (Issue #36).
  private var configuredShape: String = "capsule"
  private var configuredCornerRadius: CGFloat? = nil

  /// How far the view reaches past the glass on each side (`inset`). The
  /// glass draws its glow past its shape, and Flutter draws what it paints
  /// after a platform view above it only inside the view's bounds: past
  /// them, the glow lies over it and lightens it up to a hard edge at the
  /// bounds. Sized to cover the glow, the view keeps all of it under what
  /// Flutter paints later, and the glass is inset by as much.
  /// On the left and right the view may reach less far (`insetLeft`,
  /// `insetRight`): never past the page's edge, so during a route transition
  /// it doesn't lie over the page on top (#239).
  private var insets: UIEdgeInsets = .zero
  private var insetConstraints: [NSLayoutConstraint] = []

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    self.channel = FlutterMethodChannel(name: "CupertinoNativeLiquidGlassContainer_\(viewId)", binaryMessenger: messenger)
    self.container = CNGlassContainerView(frame: frame)
    self.container.backgroundColor = .clear
    
    // Parse arguments
    var effect: String = "regular"
    var shape: String = "capsule"
    var cornerRadius: CGFloat? = nil
    var tint: UIColor? = nil
    var interactive: Bool = false
    var isDark: Bool = false
    var appearance: String? = nil
    
    if let dict = args as? [String: Any] {
      if let effectStr = dict["effect"] as? String {
        effect = effectStr
      }
      if let shapeStr = dict["shape"] as? String {
        shape = shapeStr
      }
      if let radius = dict["cornerRadius"] as? CGFloat {
        cornerRadius = radius
      }
      if let tintInt = dict["tint"] as? Int {
        tint = UIColor(
          red: CGFloat((tintInt >> 16) & 0xFF) / 255.0,
          green: CGFloat((tintInt >> 8) & 0xFF) / 255.0,
          blue: CGFloat(tintInt & 0xFF) / 255.0,
          alpha: CGFloat((tintInt >> 24) & 0xFF) / 255.0
        )
      }
      if let interactiveBool = dict["interactive"] as? Bool {
        interactive = interactiveBool
      }
      if let isDarkBool = dict["isDark"] as? Bool {
        isDark = isDarkBool
      }
      appearance = dict["appearance"] as? String
    }
    let insets = LiquidGlassContainerPlatformView.insets(from: args)
    let style = LiquidGlassContainerPlatformView.interfaceStyle(
      appearance: appearance,
      isDark: isDark
    )
    
    // Create SwiftUI view
    let glassView = LiquidGlassContainerSwiftUI(
      effect: effect,
      shape: shape,
      cornerRadius: cornerRadius,
      tint: tint,
      interactive: interactive
    )
    self.configInteractive = interactive

    self.hostingController = UIHostingController(rootView: glassView)
    self.hostingController.view.backgroundColor = .clear
    self.hostingController.overrideUserInterfaceStyle = style
    // Don't propagate the screen's safe area into the SwiftUI glass. When the
    // container's frame reaches into the bottom safe area (e.g. a floating
    // bottom panel), UIHostingController otherwise insets the SwiftUI content
    // by the overlap, so the glass renders short of the frame's bottom edge.
    // Same issue class as the safeAreaInsets override in
    // CupertinoSwitchPlatformView.swift.
    self.hostingController.safeAreaRegions = []

    super.init()
    self.insets = insets
    container.passesTouches = !interactive
    self.configuredShape = shape
    self.configuredCornerRadius = cornerRadius
    
    // Sync Flutter's brightness mode (or the fixed appearance) with Swift at
    // initialization
    if #available(iOS 13.0, *) {
      self.hostingController.overrideUserInterfaceStyle = style
    }
    
    // Add hosting controller as child
    container.addSubview(hostingController.view)
    hostingController.view.translatesAutoresizingMaskIntoConstraints = false
    insetConstraints = [
      hostingController.view.topAnchor.constraint(equalTo: container.topAnchor, constant: insets.top),
      hostingController.view.leftAnchor.constraint(equalTo: container.leftAnchor, constant: insets.left),
      container.rightAnchor.constraint(equalTo: hostingController.view.rightAnchor, constant: insets.right),
      container.bottomAnchor.constraint(equalTo: hostingController.view.bottomAnchor, constant: insets.bottom),
    ]
    NSLayoutConstraint.activate(insetConstraints)
    
    // Set up method channel handler
    channel.setMethodCallHandler { [weak self] (call, result) in
      if call.method == "updateConfig" {
        self?.updateConfig(args: call.arguments)
        result(nil)
      } else if call.method == "setTransitioning" {
        let active = ((call.arguments as? [String: Any])?["active"] as? NSNumber)?.boolValue ?? false
        self?.applyTransitionContainment(active)
        if let container = self?.container {
          CNHaloMask.apply(container, arguments: call.arguments)
        }
        result(nil)
      } else if call.method == "setInteractive" {
        if let args = call.arguments as? [String: Any],
           let interactive = (args["interactive"] as? NSNumber)?.boolValue {
          self?._cnSetInteractive(self?.container, interactive)
          self?._cnSetInteractive(self?.hostingController.view, interactive)
          self?.setBlocked(!interactive)
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Toggle Issue #29 / #36 halo containment on container + hosting view.
  /// Clips with the same rounded shape the SwiftUI glass uses so the
  /// layer's drop shadow doesn't leak past the rounded corners and show
  /// up as four square shadow nubs behind a modal scrim.
  private func applyTransitionContainment(_ active: Bool) {
    if active {
      let radius = roundedCornerRadiusForCurrentShape()
      container.isOpaque = false
      container.clipsToBounds = true
      // With an inset the container is larger than the glass: clipping it
      // would leave the glow inside the inset. The hosting view, clipped
      // below, has the glass's own bounds.
      container.layer.cornerRadius = insets != .zero ? 0 : radius
      container.layer.backgroundColor = UIColor.clear.cgColor
      container.layer.shadowOpacity = 0
      hostingController.view.clipsToBounds = true
      hostingController.view.layer.cornerRadius = radius
      hostingController.view.isOpaque = false
      hostingController.view.layer.backgroundColor = UIColor.clear.cgColor
      hostingController.view.layer.shadowOpacity = 0
    } else {
      container.clipsToBounds = false
      container.layer.cornerRadius = 0
      hostingController.view.clipsToBounds = false
      hostingController.view.layer.cornerRadius = 0
    }
  }

  private func roundedCornerRadiusForCurrentShape() -> CGFloat {
    let bounds = hostingController.view.bounds
    switch configuredShape {
    case "circle":
      return min(bounds.width, bounds.height) / 2.0
    case "rect":
      return configuredCornerRadius ?? 0
    default:
      // Capsule — half of the shorter side gives the iOS pill shape.
      return min(bounds.width, bounds.height) / 2.0
    }
  }
  
  /// The trait the glass is drawn with: the app's brightness for
  /// `adaptive`, else the fixed light or dark look (Issue #165).
  ///
  /// The glass takes its light or dark material from this trait. On iOS
  /// 26 (seen on 26.0 and 26.2) the system also switches glass under about
  /// 65 pt on its shorter side by itself over near-black or near-white
  /// content, whatever the trait. No public API turns that off: overriding the trait on the
  /// hosting controller, its view, an effect view or its content view, and
  /// SwiftUI's `colorScheme`, all leave it switching. On iOS 27 the glass
  /// keeps the trait's look over any content.
  static func interfaceStyle(appearance: String?, isDark: Bool) -> UIUserInterfaceStyle {
    switch appearance {
    case "light": return .light
    case "dark": return .dark
    default: return isDark ? .dark : .light
    }
  }

  private func setBlocked(_ value: Bool) {
    guard value != blocked else { return }
    blocked = value
    guard configInteractive else { return }
    let view = hostingController.rootView
    hostingController.rootView = LiquidGlassContainerSwiftUI(
      effect: view.effect,
      shape: view.shape,
      cornerRadius: view.cornerRadius,
      tint: view.tint,
      interactive: !value
    )
  }

  private func updateConfig(args: Any?) {
    guard let dict = args as? [String: Any] else { return }
    
    var effect: String = "regular"
    var shape: String = "capsule"
    var cornerRadius: CGFloat? = nil
    var tint: UIColor? = nil
    var interactive: Bool = false
    var isDark: Bool = false
    
    if let effectStr = dict["effect"] as? String {
      effect = effectStr
    }
    if let shapeStr = dict["shape"] as? String {
      shape = shapeStr
    }
    if let radius = dict["cornerRadius"] as? CGFloat {
      cornerRadius = radius
    }
    if let tintInt = dict["tint"] as? Int {
      tint = UIColor(
        red: CGFloat((tintInt >> 16) & 0xFF) / 255.0,
        green: CGFloat((tintInt >> 8) & 0xFF) / 255.0,
        blue: CGFloat(tintInt & 0xFF) / 255.0,
        alpha: CGFloat((tintInt >> 24) & 0xFF) / 255.0
      )
    }
    if let interactiveBool = dict["interactive"] as? Bool {
      interactive = interactiveBool
    }
    if let isDarkBool = dict["isDark"] as? Bool {
      isDark = isDarkBool
    }
    let appearance = dict["appearance"] as? String
    setInsets(Self.insets(from: dict))
    
    // Update the SwiftUI view
    configInteractive = interactive
    container.passesTouches = !interactive
    let newGlassView = LiquidGlassContainerSwiftUI(
      effect: effect,
      shape: shape,
      cornerRadius: cornerRadius,
      tint: tint,
      interactive: interactive && !blocked
    )

    hostingController.rootView = newGlassView
    hostingController.overrideUserInterfaceStyle = Self.interfaceStyle(
      appearance: appearance,
      isDark: isDark
    )
    // Keep stored config in sync for `applyTransitionContainment`.
    self.configuredShape = shape
    self.configuredCornerRadius = cornerRadius
  }
  
  func view() -> UIView {
    return container
  }

  /// `inset` on every side, with `insetLeft` and `insetRight` in its place
  /// on those sides when given.
  static func insets(from args: Any?) -> UIEdgeInsets {
    let dict = args as? [String: Any]
    func value(_ key: String) -> CGFloat? {
      (dict?[key] as? NSNumber).map { CGFloat(max($0.doubleValue, 0)) }
    }
    let inset = value("inset") ?? 0
    return UIEdgeInsets(
      top: inset,
      left: value("insetLeft") ?? inset,
      bottom: inset,
      right: value("insetRight") ?? inset
    )
  }

  private func setInsets(_ value: UIEdgeInsets) {
    guard value != insets else { return }
    insets = value
    // Order: top, left, right, bottom, as created.
    let constants = [value.top, value.left, value.right, value.bottom]
    for (constraint, constant) in zip(insetConstraints, constants) {
      constraint.constant = constant
    }
  }

  /// Turns this view's touches on or off. Not its subviews: turning them
  /// back on would also turn on the ones UIKit keeps off, such as a button's
  /// label and image, which would then take its taps (#124).
  private func _cnSetInteractive(_ view: UIView?, _ interactive: Bool) {
    view?.isUserInteractionEnabled = interactive
  }
}

@available(iOS 26.0, *)
struct LiquidGlassContainerSwiftUI: View {
  let effect: String
  let shape: String
  let cornerRadius: CGFloat?
  let tint: UIColor?
  let interactive: Bool

  /// Observe transition state to disable glass effect during navigation
  @ObservedObject private var transitionObserver = CNTransitionObserver.shared

  var body: some View {
    GeometryReader { geometry in
      shapeForConfig()
        .fill(Color.clear)
        .contentShape(shapeForConfig())
        .allowsHitTesting(false)  // Always false - let Flutter handle gestures
        .applyConditionalGlassEffectForContainer(
          isTransitioning: transitionObserver.isTransitioning,
          glass: glassEffectForConfig(),
          shape: shapeForConfig()
        )
        .frame(width: geometry.size.width, height: geometry.size.height)
        .animation(.easeInOut(duration: 0.25), value: effect)
        .animation(.easeInOut(duration: 0.25), value: shape)
        .animation(.easeInOut(duration: 0.25), value: cornerRadius)
        .animation(.easeInOut(duration: 0.25), value: tint)
        .animation(.easeInOut(duration: 0.25), value: interactive)
    }
  }
  
  private func glassEffectForConfig() -> Glass {
    // `prominent` still has no SwiftUI counterpart, so it keeps falling back to regular.
    var glass: Glass = effect == "clear" ? .clear : .regular
    
    if let tintColor = tint {
      glass = glass.tint(Color(tintColor))
    }
    
    if interactive {
      glass = glass.interactive()
    }
    
    return glass
  }
  
  private func shapeForConfig() -> some Shape {
    switch shape {
    case "rect":
      if let radius = cornerRadius {
        return AnyShape(RoundedRectangle(cornerRadius: radius))
      }
      return AnyShape(RoundedRectangle(cornerRadius: 0))
    case "circle":
      return AnyShape(Circle())
    default: // capsule
      return AnyShape(Capsule())
    }
  }
}

// Helper to apply glass effect conditionally based on transition state for containers
@available(iOS 26.0, *)
extension View {
  @ViewBuilder
  func applyConditionalGlassEffectForContainer<S: Shape>(isTransitioning: Bool, glass: Glass, shape: S) -> some View {
    if isTransitioning {
      // During transitions, use a simple background instead of glass to prevent sampling artifacts
      self.background(
        shape
          .fill(Color(UIColor.systemBackground).opacity(0.8))
      )
    } else {
      // Normal state - apply full glass effect
      self.glassEffect(glass, in: shape)
    }
  }
}

// Fallback for iOS < 26.
//
// Must register a MethodChannel no-op handler so Dart-side calls like
/// The glass's root view. Flutter wraps it in a touch view and a clipping
/// view, both as big as it, and those take every touch inside its bounds,
/// before the native views painted under it. Unless the glass is
/// interactive, it takes no touches of its own, so it turns them off too:
/// a touch on the glass or its glow then reaches the native view under it,
/// and Flutter gets it from there as from anywhere else (#229). On macOS
/// the glass view's `hitTest` already returns nil.
@available(iOS 26.0, *)
final class CNGlassContainerView: UIView {
  var passesTouches = true {
    didSet {
      if passesTouches != oldValue { applyToWrappers() }
    }
  }

  override func didMoveToSuperview() {
    super.didMoveToSuperview()
    applyToWrappers()
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    applyToWrappers()
  }

  /// The clipping view is added when the view is first shown, hence
  /// `didMoveToWindow` too. Views of other classes are left alone.
  private func applyToWrappers() {
    guard let touchView = superview,
          NSStringFromClass(type(of: touchView)).hasSuffix("TouchInterceptingView")
    else { return }
    touchView.isUserInteractionEnabled = !passesTouches
    if let clipView = touchView.superview,
       NSStringFromClass(type(of: clipView)).hasSuffix("ChildClippingView") {
      clipView.isUserInteractionEnabled = !passesTouches
    }
  }
}

// setTransitioning (Issue #29 halo containment) and setInteractive
// (ModalHideMixin) don't throw MissingPluginException. Same fix as the
// CupertinoGlassButtonGroup fallback.
class FallbackLiquidGlassContainerView: NSObject, FlutterPlatformView {
  private let container: UIView
  private let channel: FlutterMethodChannel

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    self.container = UIView(frame: frame)
    self.container.backgroundColor = .clear
    self.channel = FlutterMethodChannel(
      name: "CupertinoNativeLiquidGlassContainer_\(viewId)",
      binaryMessenger: messenger
    )
    super.init()
    self.channel.setMethodCallHandler { _, result in result(nil) }
  }

  func view() -> UIView {
    return container
  }
}

