import SwiftUI
import UIKit

enum CinemaTheme {
    static let obsidian = Color(hex: 0x080808)
    static let surface = Color(hex: 0x121212)
    static let surfaceElevated = Color(hex: 0x181818)
    static let surfaceHighlight = Color(hex: 0x222222)

    static let crimsonPrimary = Color(hex: 0xE50914)
    static let crimsonSoft = Color(hex: 0xFF3B45)
    static let crimsonContainer = Color(hex: 0x2B070A)

    static let shieldGold = Color(hex: 0xFFB800)
    static let shieldEmerald = Color(hex: 0x22C55E)

    static let textPrimary = Color(hex: 0xFFFFFF)
    static let textSecondary = Color(hex: 0xB3B3B3)
    static let textMuted = Color(hex: 0x808080)
    static let dividerSubtle = Color(hex: 0x222222)

    static let instagramGradient = LinearGradient(
        colors: [
            Color(hex: 0xF58529),
            Color(hex: 0xDD2A7B),
            Color(hex: 0x8134AF),
        ],
        startPoint: .bottomLeading,
        endPoint: .topTrailing
    )

    static let instagramHorizontalGradient = LinearGradient(
        colors: [
            Color(hex: 0xF58529),
            Color(hex: 0xDD2A7B),
            Color(hex: 0x8134AF),
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    static func outfitFont(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        // Note: outfit.ttf in Resources/Fonts is static Outfit Thin; fall back to bold system display when heavier weights are needed
        if weight == .ultraLight || weight == .thin,
           UIFont(name: "OutfitThin-Regular", size: size) != nil {
            return Font.custom("OutfitThin-Regular", size: size)
        }
        return Font.system(size: size, weight: weight, design: .default)
    }

    static func jakartaFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        if UIFont(name: "PlusJakartaSans-Regular", size: size) != nil {
            return Font.custom("Plus Jakarta Sans", size: size).weight(weight)
        }
        return Font.system(size: size, weight: weight, design: .default)
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
