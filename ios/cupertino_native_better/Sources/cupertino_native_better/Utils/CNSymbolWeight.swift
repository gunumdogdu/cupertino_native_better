import SwiftUI
import UIKit

/// `CNSymbol.weight` as Dart sends it: the name of a `CNSymbolWeight` value
/// (`"semibold"`), or nothing for the system's default.
enum CNSymbolWeight {
  /// The UIKit weight for [name], or `nil` for none.
  static func symbolWeight(_ name: Any?) -> UIImage.SymbolWeight? {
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
  static func fontWeight(_ name: Any?) -> Font.Weight? {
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

  /// [image] drawn at [name]'s weight, keeping its size and colours; the
  /// image itself when there's no weight or it isn't a symbol.
  static func apply(_ name: Any?, to image: UIImage?) -> UIImage? {
    guard let image, let weight = symbolWeight(name), image.isSymbolImage else {
      return image
    }
    return image.applyingSymbolConfiguration(
      UIImage.SymbolConfiguration(weight: weight)
    ) ?? image
  }
}

extension View {
  /// Draws an `Image(systemName:)` at `CNSymbol.weight` ([weight], the Dart
  /// name), where SwiftUI can (iOS 16+); unchanged without one.
  @ViewBuilder
  func cnSymbolWeight(_ weight: Any?) -> some View {
    if let w = CNSymbolWeight.fontWeight(weight), #available(iOS 16.0, *) {
      self.fontWeight(w)
    } else {
      self
    }
  }
}
