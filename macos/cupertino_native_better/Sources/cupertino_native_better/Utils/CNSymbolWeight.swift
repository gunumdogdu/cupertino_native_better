import AppKit
import SwiftUI

/// `CNSymbol.weight` as Dart sends it: the name of a `CNSymbolWeight` value
/// (`"semibold"`), or nothing for the system's default.
enum CNSymbolWeight {
  /// The AppKit weight for [name], or `nil` for none.
  static func fontWeight(_ name: Any?) -> NSFont.Weight? {
    switch name as? String {
    case "ultraLight": return .ultraLight
    case "thin": return .thin
    case "light": return .light
    case "regular": return .regular
    case "medium": return .medium
    case "semibold": return .semibold
    case "bold": return .bold
    case "heavy": return .heavy
    case "black": return .black
    default: return nil
    }
  }

  /// The SwiftUI weight for [name], or `nil` for none.
  static func swiftUIWeight(_ name: Any?) -> Font.Weight? {
    switch name as? String {
    case "ultraLight": return .ultraLight
    case "thin": return .thin
    case "light": return .light
    case "regular": return .regular
    case "medium": return .medium
    case "semibold": return .semibold
    case "bold": return .bold
    case "heavy": return .heavy
    case "black": return .black
    default: return nil
    }
  }

  /// [image] drawn at [pointSize] and [name]'s weight; the image itself when
  /// there's no weight.
  static func apply(_ name: Any?, pointSize: CGFloat, to image: NSImage) -> NSImage {
    guard let weight = fontWeight(name) else { return image }
    return image.applyingSymbolConfiguration(
      NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
    ) ?? image
  }
}

extension View {
  /// Draws an `Image(systemName:)` at `CNSymbol.weight` ([weight], the Dart
  /// name), where SwiftUI can (macOS 13+); unchanged without one.
  @ViewBuilder
  func cnSymbolWeight(_ weight: Any?) -> some View {
    if let w = CNSymbolWeight.swiftUIWeight(weight), #available(macOS 13.0, *) {
      self.fontWeight(w)
    } else {
      self
    }
  }
}
