//
//  ChopnowTheme.swift
//  Chopnow
//

import SwiftUI
import CoreText

// MARK: - Colour tokens (dark)

nonisolated extension Color {
    /// bg/canvas
    static let chopCanvas = Color(hex: 0x0E0D0C)
    /// text/primary
    static let chopTextPrimary = Color(hex: 0xF5F4F0)
    /// text/secondary
    static let chopTextSecondary = Color(hex: 0xA8A49C)
    /// The near-black used for "now" in the wordmark.
    static let chopInk = Color(hex: 0x1A1716)
    /// brand/mandarin
    static let chopMandarin = Color(hex: 0xFF6B35)
    /// A deeper mandarin used at the dark end of brand gradients.
    static let chopMandarinDeep = Color(hex: 0xF2541B)
    /// The lighter, warmer end of brand gradients.
    static let chopMandarinLight = Color(hex: 0xFF8A3D)
    /// brand/text
    static let chopBrandText = Color(hex: 0xFF8A66)
    /// brand/tint
    static let chopBrandTint = Color(hex: 0x3A1E14)
    /// reward/golden
    static let chopGolden = Color(hex: 0xFFB300)
    /// feedback/success
    static let chopSuccess = Color(hex: 0x4ADE80)

    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

nonisolated extension LinearGradient {
    /// The left-to-right mandarin gradient used on primary buttons and selected chips.
    static let chopBrand = LinearGradient(
        colors: [.chopMandarinLight, .chopMandarinDeep],
        startPoint: .leading,
        endPoint: .trailing
    )
}

// MARK: - Typography

/// Plus Jakarta Sans, the Chopnow brand typeface.
enum JakartaWeight: String, CaseIterable {
    case regular = "PlusJakartaSans-Regular"
    case medium = "PlusJakartaSans-Medium"
    case semibold = "PlusJakartaSans-SemiBold"
    case bold = "PlusJakartaSans-Bold"
    case extraBold = "PlusJakartaSans-ExtraBold"
}

extension Font {
    /// Plus Jakarta Sans at the given size, scaling with Dynamic Type relative to `textStyle`.
    static func jakarta(_ weight: JakartaWeight, size: CGFloat, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        BrandFontRegistry.registerIfNeeded()
        return .custom(weight.rawValue, size: size, relativeTo: textStyle)
    }
}

/// Registers the bundled font files with the system the first time a brand font is requested,
/// so the fonts work in the app and in previews without Info.plist entries.
enum BrandFontRegistry {
    private static let registration: Void = {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()

    static func registerIfNeeded() {
        _ = registration
    }
}
