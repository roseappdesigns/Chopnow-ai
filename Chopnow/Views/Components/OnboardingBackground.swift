//
//  OnboardingBackground.swift
//  Chopnow
//

import SwiftUI

/// The living background behind onboarding: a slowly drifting mesh gradient with film grain.
struct OnboardingBackground: View {
    enum Style {
        /// Bright mandarin, used behind the splash logo.
        case brand
        /// Near-black with warm embers, used behind everything else.
        case ember
    }

    var style: Style

    var body: some View {
        ZStack {
            DriftingMeshGradient(colors: Self.emberColors)

            DriftingMeshGradient(colors: Self.brandColors)
                .opacity(style == .brand ? 1 : 0)
        }
        // Grain is drawn by a Metal shader so it stays crisp over the animated gradient.
        .colorEffect(ShaderLibrary.filmGrain(.float(0.05)))
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.9), value: style)
        .accessibilityHidden(true)
    }

    // Colours run row by row, top-left to bottom-right, on a 3 x 3 grid.

    private static let emberColors: [Color] = [
        Color(hex: 0x21150D), Color(hex: 0x1B120C), Color(hex: 0x3B2313),
        Color(hex: 0x2A150B), Color(hex: 0x120E0B), Color(hex: 0x1D130D),
        Color(hex: 0x54240E), Color(hex: 0x1C100A), Color(hex: 0x0E0C0B)
    ]

    private static let brandColors: [Color] = [
        Color(hex: 0xFF9A3F), Color(hex: 0xF28B3B), Color(hex: 0xDB6A2B),
        Color(hex: 0xF28A3A), Color(hex: 0xE07B36), Color(hex: 0xBE4E1D),
        Color(hex: 0xC8561F), Color(hex: 0xA8481D), Color(hex: 0x40200F)
    ]
}

/// A 3 x 3 mesh gradient whose inner control points wander slowly over time.
private struct DriftingMeshGradient: View {
    let colors: [Color]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            MeshGradient(
                width: 3,
                height: 3,
                points: points(at: timeline.date.timeIntervalSinceReferenceDate),
                colors: colors,
                smoothsColors: true
            )
            // The points already move every frame. If an animation from elsewhere reaches
            // them, a new one is stacked on each frame and the app stalls.
            .transaction { transaction in
                transaction.animation = nil
            }
        }
    }

    /// Corners stay pinned; edge midpoints slide along their edge and the centre roams freely.
    private func points(at time: TimeInterval) -> [SIMD2<Float>] {
        func wave(_ speed: Double, _ amount: Double, offset: Double = 0) -> Float {
            Float(sin(time * speed + offset) * amount)
        }

        return [
            [0, 0], [0.5 + wave(0.42, 0.10), 0], [1, 0],
            [0, 0.5 + wave(0.35, 0.12, offset: 1.3)],
            [0.5 + wave(0.31, 0.18, offset: 0.6), 0.5 + wave(0.27, 0.16, offset: 2.1)],
            [1, 0.5 + wave(0.38, 0.12, offset: 4.0)],
            [0, 1], [0.5 + wave(0.33, 0.12, offset: 2.7), 1], [1, 1]
        ]
    }
}

#Preview("Ember") {
    OnboardingBackground(style: .ember)
}

#Preview("Brand") {
    OnboardingBackground(style: .brand)
}
