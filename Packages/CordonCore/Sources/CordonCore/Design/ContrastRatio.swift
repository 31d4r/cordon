import Foundation

/// An sRGB color, used to check brand color contrast in unit tests.
public struct RGBColor: Hashable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    /// WCAG 2.x relative luminance.
    public var relativeLuminance: Double {
        func channel(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    /// WCAG contrast ratio between two colors, from 1 to 21.
    public func contrastRatio(with other: RGBColor) -> Double {
        let lighter = max(relativeLuminance, other.relativeLuminance)
        let darker = min(relativeLuminance, other.relativeLuminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}

/// Brand and text colors. These values must match `AccentColor` and `SecondaryText`
/// in the app's asset catalog.
public enum BrandPalette {
    public static let accentLight = RGBColor(hex: 0x4450C8)
    public static let accentDark = RGBColor(hex: 0x9AA3F7)
    /// Replaces the system secondary label, which is below 4.5:1 on grouped backgrounds.
    public static let secondaryTextLight = RGBColor(hex: 0x545458)
    public static let secondaryTextDark = RGBColor(hex: 0xAEAEB2)

    /// System surfaces the accent appears on as text or tint.
    public static let lightSurfaces = [RGBColor(hex: 0xFFFFFF), RGBColor(hex: 0xF2F2F7)]
    public static let darkSurfaces = [RGBColor(hex: 0x000000), RGBColor(hex: 0x1C1C1E), RGBColor(hex: 0x2C2C2E)]
}
