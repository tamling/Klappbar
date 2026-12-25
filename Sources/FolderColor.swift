import AppKit
import SwiftUI

/// Color of the Hidden folder. Text and switches follow from it, so that they stay readable on every color.
struct FolderColor: Equatable {
    static let standard = FolderColor(red: 0x73, green: 0xBA, blue: 0xF5)

    let red: UInt8
    let green: UInt8
    let blue: UInt8

    init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    init?(_ color: NSColor) {
        guard let color = color.usingColorSpace(.sRGB) else { return nil }
        func byte(_ value: CGFloat) -> UInt8 { UInt8((min(max(value, 0), 1) * 255).rounded()) }
        self.init(red: byte(color.redComponent), green: byte(color.greenComponent), blue: byte(color.blueComponent))
    }

    /// Reads the form that is saved in the settings, for example "73BAF5".
    init?(hex: String) {
        guard hex.count == 6, let value = UInt32(hex, radix: 16) else { return nil }
        self.init(red: UInt8(value >> 16 & 0xFF), green: UInt8(value >> 8 & 0xFF), blue: UInt8(value & 0xFF))
    }

    var hex: String { String(format: "%02X%02X%02X", Int(red), Int(green), Int(blue)) }

    var nsColor: NSColor {
        NSColor(srgbRed: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
    }

    /// White text on dark colors, dark text on light ones, whichever has the higher contrast.
    var isDark: Bool {
        let own = Self.luminance(red, green, blue) + 0.05
        return 1.05 / own > own / (Self.luminance(3, 13, 33) + 0.05)
    }

    var ink: Color { isDark ? .white : Color(nsColor: FolderColor(red: 3, green: 13, blue: 33).nsColor) }

    /// The gradient only ever moves away from the text color, so the chosen color is the worst case for contrast.
    var gradient: [Color] {
        isDark ? [mixed(with: 0, by: 0), mixed(with: 0, by: 0.15)] : [mixed(with: 1, by: 0.3), mixed(with: 1, by: 0)]
    }

    private func mixed(with target: Double, by share: Double) -> Color {
        func mix(_ value: UInt8) -> Double { Double(value) / 255 * (1 - share) + target * share }
        return Color(.sRGB, red: mix(red), green: mix(green), blue: mix(blue), opacity: 1)
    }

    /// Relative luminance as defined by WCAG.
    private static func luminance(_ red: UInt8, _ green: UInt8, _ blue: UInt8) -> Double {
        func linear(_ value: UInt8) -> Double {
            let part = Double(value) / 255
            return part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }
}
