import SwiftUI
import UIKit

/// SwiftUI button view with full Liquid Glass support using glassEffect() modifier.
/// This provides full blending and morphing capabilities when used in groups.
@available(iOS 26.0, *)
struct GlassButtonSwiftUI: View {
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
  var namespace: Namespace.ID
  let config: GlassButtonConfig
  let badgeCount: Int?
  /// When false, the button skips applying its own `.glassEffect()`. Used
  /// by `CNGlassButtonGroup` so a single shared glass effect can be applied
  /// at the group level (uniform pill outline) while each button keeps its
  /// own `Button(action:)` for per-button hit-testing.
  var applyOwnGlass: Bool = true
  /// `CNSymbol.weight` of an SF Symbol named by `iconName`; nil draws the
  /// default. (An `iconImage` carries its own weight.)
  var iconWeight: Font.Weight? = nil

  /// Computes the effective icon color. An explicit per-icon color wins over
  /// the control tint; when neither is provided the system/glass default
  /// (automatic adaptive foreground) applies.
  private var effectiveIconColor: Color? {
    if isProminentClear { return iconColor ?? .white }
    return iconColor ?? tint
  }

  /// `prominentClearGlass` tints the glass itself with [tint], so its content
  /// is white, as on `prominentGlass` and the UIKit path.
  private var isProminentClear: Bool { style == "prominentClearGlass" }

  /// The side of an icon-only button: the icon plus its larger padding pair,
  /// and never below minHeight.
  private var iconOnlySide: CGFloat {
    let p = config.padding
    let padding = max(p.leading + p.trailing, p.top + p.bottom)
    return max(config.minHeight, iconSize + padding)
  }

  /// A UIButton centres a symbol by its alignment rect, so a symbol with
  /// content outside it (the arrow of `square.and.arrow.up`) sits off its
  /// bounds' centre. SwiftUI centres the bounds; this moves the glyph to
  /// where a CNButton draws it.
  private func symbolAlignmentOffset(_ name: String) -> CGSize {
    let config = UIImage.SymbolConfiguration(
      pointSize: iconSize, weight: uiSymbolWeight, scale: .large)
    guard let image = UIImage(systemName: name, withConfiguration: config) else {
      return .zero
    }
    let insets = image.alignmentRectInsets
    return CGSize(
      width: (insets.right - insets.left) / 2,
      height: (insets.bottom - insets.top) / 2)
  }

  private var uiSymbolWeight: UIImage.SymbolWeight {
    switch iconWeight {
    case .ultraLight?: return .ultraLight
    case .thin?: return .thin
    case .light?: return .light
    case .medium?: return .medium
    case .semibold?: return .semibold
    case .bold?: return .bold
    case .heavy?: return .heavy
    case .black?: return .black
    default: return .regular
    }
  }

  var body: some View {
    Button(action: onPressed) {
      HStack(spacing: config.spacing) {
        if let icon = iconImage {
          Image(uiImage: icon)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: iconSize, height: iconSize)
            .foregroundColor(effectiveIconColor)
        } else if let iconName = iconName {
          // A UIButton draws symbols at the large scale; SwiftUI defaults to
          // medium, which made these icons ~1.3x smaller than a CNButton's at
          // the same size (#235).
          // The layout box stays iconSize, so the button keeps the size the
          // Dart side and the badge estimate expect; the larger glyph is
          // centred and draws into the padding.
          Image(systemName: iconName)
            .font(.system(size: iconSize, weight: iconWeight ?? .regular))
            .imageScale(.large)
            .foregroundColor(effectiveIconColor)
            .offset(symbolAlignmentOffset(iconName))
            .frame(width: iconSize, height: iconSize)
        }

        if let title = title {
          Text(title)
            .foregroundColor(isProminentClear ? .white : (tint != nil ? Color(tint!) : nil))
        }
      }
      .padding(config.padding)
      // An icon-only button is square, so a round one is a circle rather
      // than an oval a few points narrower or wider than it is tall.
      .frame(
        minWidth: title == nil ? iconOnlySide : nil,
        minHeight: title == nil ? iconOnlySide : config.minHeight
      )
      .contentShape(shapeForStyle(isRound, borderRadius: config.borderRadius))
      .applyConditionalGlassEffect(
        apply: applyOwnGlass,
        glass: glassEffectForStyle(style, interactive: glassEffectInteractive),
        shape: shapeForStyle(isRound, borderRadius: config.borderRadius),
        unionId: glassEffectUnionId,
        glassEffectId: glassEffectId,
        namespace: namespace
      )
      .animation(.easeInOut(duration: 0.25), value: iconSize)
      .animation(.easeInOut(duration: 0.25), value: iconColor)
      .animation(.easeInOut(duration: 0.25), value: tint)
      .animation(.easeInOut(duration: 0.25), value: style)
      .animation(.easeInOut(duration: 0.25), value: config.spacing)
      .animation(.easeInOut(duration: 0.25), value: config.padding)
      .animation(.easeInOut(duration: 0.25), value: config.minHeight)
      .animation(.easeInOut(duration: 0.25), value: config.borderRadius)
    }
    .disabled(!isEnabled)
    .buttonStyle(NoHighlightButtonStyle())
    .badge(badgeCount != nil && badgeCount! > 0 ? (badgeCount! > 99 ? "99+" : "\(badgeCount!)") : nil)
    // Disable hit testing on the button when not interactive
    .allowsHitTesting(isEnabled && isInteractive)
  }
  
  private func glassEffectForStyle(_ style: String, interactive: Bool) -> Glass {
    // Regular glass for every style but the clear ones. The prominent styles
    // cannot use SwiftUI's `.glassProminent` button style, which draws its own
    // glass and so cannot join a `glassEffectUnion`; `prominentClearGlass`
    // tints the clear glass instead.
    var glass: Glass
    switch style {
    case "clearGlass":
      glass = .clear
    case "prominentClearGlass":
      glass = Glass.clear.tint(tint)
    default:
      glass = .regular
    }
    
    // Make glass interactive if requested
    if interactive {
      glass = glass.interactive()
    }
    
    return glass
  }
  
  private func shapeForStyle(_ isRound: Bool, borderRadius: CGFloat?) -> some Shape {
    // If borderRadius is provided, use it
    if let radius = borderRadius {
      return AnyShape(RoundedRectangle(cornerRadius: radius))
    }
    // If no borderRadius provided, use capsule for round buttons
    if isRound {
      return AnyShape(Capsule())
    }
    // For non-round buttons without radius, also use capsule (as per user requirement)
    return AnyShape(Capsule())
  }
}

// Apply the per-button glassEffect + union/id modifiers ONLY when
// `apply` is true. When false (group mode), the button skips its own glass
// and relies on the group's outer .glassEffect to produce one uniform pill.
@available(iOS 26.0, *)
extension View {
  @ViewBuilder
  func applyConditionalGlassEffect(
    apply: Bool,
    glass: Glass,
    shape: some Shape,
    unionId: String?,
    glassEffectId: String?,
    namespace: Namespace.ID
  ) -> some View {
    if apply {
      self
        .glassEffect(glass, in: shape)
        .applyGlassEffectModifiers(unionId: unionId, id: glassEffectId, namespace: namespace)
    } else {
      self
    }
  }
}

// Helper to apply glass effect modifiers conditionally
@available(iOS 26.0, *)
extension View {
  @ViewBuilder
  func applyGlassEffectModifiers(unionId: String?, id: String?, namespace: Namespace.ID) -> some View {
    if let unionId = unionId {
      if let id = id {
        self
          .glassEffectUnion(id: unionId, namespace: namespace)
          .glassEffectID(id, in: namespace)
      } else {
        self
          .glassEffectUnion(id: unionId, namespace: namespace)
      }
    } else if let id = id {
      self
        .glassEffectID(id, in: namespace)
    } else {
      self
    }
  }
}

// Custom button style that removes all highlights and press effects
@available(iOS 26.0, *)
struct NoHighlightButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      // No opacity or scale changes - let the glass effect handle visual feedback
  }
}

// Type erasure for Shape
@available(iOS 26.0, *)
struct AnyShape: Shape {
  private let _path: (CGRect) -> Path
  
  init<S: Shape>(_ shape: S) {
    _path = shape.path(in:)
  }
  
  func path(in rect: CGRect) -> Path {
    return _path(rect)
  }
}

/// Set while a modal is above a SwiftUI glass button (`setInteractive`).
/// Turning off the views' touches isn't enough: iOS 26's interactive glass
/// plays its press from touches the views never get, so the glass stops
/// being interactive too (#124).
final class CNGlassModalBlock: ObservableObject {
  @Published var blocked = false
}
