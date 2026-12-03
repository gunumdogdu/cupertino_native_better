import UIKit

/// A container that gives the views inside it no safe area.
///
/// UIKit works out a view's safe area when it lays the view out, from where
/// the view is at that moment. Flutter moves a platform view without that
/// layout, so a native view laid out while it passed the status bar or the
/// home indicator kept that inset after it scrolled on (#218). A SwiftUI host
/// then centred its content in what was left of its height: a `CNSwitch` sat
/// 17 pt above its row, or about 30 pt below it.
///
/// `UIHostingController.safeAreaRegions = []` keeps the host's own SwiftUI
/// layout out of it, but not the UIKit views inside: on iOS 26 the system
/// stepper (`UIStepper`, which SwiftUI's `Stepper` wraps) draws through a
/// SwiftUI host of its own, which took the stale inset and moved the
/// stepper. Subviews read their safe area from this view, so everything
/// inside gets none.
final class CNNoSafeAreaView: UIView {
  override var safeAreaInsets: UIEdgeInsets { .zero }

  /// A clear container that [content] fills, following its size.
  static func wrapping(_ content: UIView) -> CNNoSafeAreaView {
    let container = CNNoSafeAreaView(frame: content.frame)
    container.backgroundColor = .clear
    container.isOpaque = false
    content.frame = container.bounds
    content.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    container.addSubview(content)
    return container
  }
}
