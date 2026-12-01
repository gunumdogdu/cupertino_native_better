import Flutter
import UIKit

/// An empty native view that `CNSliceBridge` places right before a native
/// view of this package while Flutter content could be cut out above it
/// (#192, #205).
///
/// The engine draws the Flutter content painted after each native view into
/// an overlay only where it touches a native view painted before it; the
/// rest goes to the base layer, from which earlier overlays have been cut.
/// This view covers the whole screen, so everything painted after it
/// touches it and is drawn in an overlay. Clips don't change that: the
/// engine measures a native view without its clips.
///
/// It shows nothing and takes no touches (its wrapper doesn't either, so
/// touches reach what is under it as before) and VoiceOver skips it.
final class CNSliceSentinelPlatformView: NSObject, FlutterPlatformView {
  private let sentinel = CNSliceSentinelUIView()

  func view() -> UIView { sentinel }
}

final class CNSliceSentinelUIView: UIView {
  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    isOpaque = false
    isUserInteractionEnabled = false
    isAccessibilityElement = false
    accessibilityElementsHidden = true
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  override func didMoveToSuperview() {
    super.didMoveToSuperview()
    disableWrappers()
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    disableWrappers()
  }

  /// Flutter wraps each native view in a touch view and a clipping view,
  /// both as big as it. The clipping view counts a point as inside when
  /// the touch view is there, whether it takes touches or not, so both
  /// would take the touches meant for the native views under this one (a
  /// switch under the screen-wide view placed before the next switch).
  /// They are this view's own and are added when it is created (the
  /// clipping view once it is first shown, hence `didMoveToWindow`).
  private func disableWrappers() {
    guard let touchView = superview else { return }
    touchView.isUserInteractionEnabled = false
    touchView.accessibilityElementsHidden = true
    if let clipView = touchView.superview,
       NSStringFromClass(type(of: clipView)).hasSuffix("ChildClippingView") {
      clipView.isUserInteractionEnabled = false
      clipView.accessibilityElementsHidden = true
    }
  }

  override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { false }
}

final class CNSliceSentinelFactory: NSObject, FlutterPlatformViewFactory {
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CNSliceSentinelPlatformView()
  }
}
