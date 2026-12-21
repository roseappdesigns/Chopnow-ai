//
//  PicksHeroView.swift
//  Chopnow
//

import SwiftUI

/// O3 hero · "Three picks, each with a reason". Spice counts the dishes it checked,
/// then deals three suggestion cards onto the screen.
struct PicksHeroView: View {
    let suggestions: [DishSuggestion]
    let spiceNamespace: Namespace.ID

    @State private var checkedCount = 0

    private static let totalChecked = 214

    /// Where each card comes to rest, in the hero's 402 x 440 design space.
    private static let placements: [(center: CGPoint, rotation: Double)] = [
        (CGPoint(x: 200, y: 132), 1.4),
        (CGPoint(x: 204, y: 231), -2.6),
        (CGPoint(x: 198, y: 354), 3.4)
    ]

    var body: some View {
        ZStack {
            // Later cards sit underneath earlier ones, so draw them first.
            ForEach(Array(suggestions.enumerated()).reversed(), id: \.element.id) { index, suggestion in
                let placement = Self.placements[index % Self.placements.count]

                DealtCard(restingRotation: placement.rotation, delay: 0.25 + Double(index) * 0.16) {
                    SuggestionCard(suggestion: suggestion)
                }
                .position(placement.center)
            }

            checkedBadge
                .position(x: 201, y: 42)
        }
        .frame(width: 402, height: 440)
        .task {
            await countUp()
        }
    }

    private var checkedBadge: some View {
        HStack(spacing: 8) {
            SpiceBadge(size: 22)
                .matchedGeometryEffect(id: SpiceGeometryID.spice, in: spiceNamespace)

            Text("Spice checked \(checkedCount) dishes nearby")
                .font(.jakarta(.medium, size: 14, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(checkedCount)))
        }
        .padding(.leading, 8)
        .padding(.trailing, 14)
        .frame(height: 36)
        .background(Color.chopBrandTint.opacity(0.85), in: Capsule())
        .overlay {
            Capsule().strokeBorder(Color.chopMandarin.opacity(0.45), lineWidth: 1)
        }
    }

    /// Runs the counter up to the total, slowing down as it gets close.
    private func countUp() async {
        let steps = 26
        do {
            try await Task.sleep(for: .seconds(0.2))
            for step in 1...steps {
                let progress = Double(step) / Double(steps)
                // Ease out: big jumps first, single digits at the end.
                let eased = 1 - pow(1 - progress, 3)
                withAnimation(.snappy(duration: 0.12)) {
                    checkedCount = Int((Double(Self.totalChecked) * eased).rounded())
                }
                try await Task.sleep(for: .milliseconds(38))
            }
        } catch {
            // The page was dismissed mid-count.
        }
    }
}

/// Drops its content in from above with a tumble, like a card being dealt.
private struct DealtCard<Content: View>: View {
    let restingRotation: Double
    let delay: Double
    @ViewBuilder let content: Content

    /// Flipped when the card appears, which plays the keyframes once.
    @State private var isDealt = false

    private struct Motion {
        var offsetY: CGFloat = -150
        var rotation = -14.0
        var scale = 0.86
        var opacity = 0.0
    }

    var body: some View {
        KeyframeAnimator(initialValue: Motion(), trigger: isDealt) { motion in
            content
                .rotationEffect(.degrees(restingRotation + motion.rotation))
                .scaleEffect(motion.scale)
                .offset(y: motion.offsetY)
                .opacity(motion.opacity)
        } keyframes: { _ in
            KeyframeTrack(\.offsetY) {
                LinearKeyframe(-150, duration: delay)
                SpringKeyframe(0, duration: 0.75, spring: .bouncy(duration: 0.55, extraBounce: 0.12))
            }
            KeyframeTrack(\.rotation) {
                LinearKeyframe(-14, duration: delay)
                // Overshoot past the resting angle, then settle.
                CubicKeyframe(5, duration: 0.32)
                SpringKeyframe(0, duration: 0.55, spring: .bouncy)
            }
            KeyframeTrack(\.scale) {
                LinearKeyframe(0.86, duration: delay)
                SpringKeyframe(1, duration: 0.6, spring: .snappy)
            }
            KeyframeTrack(\.opacity) {
                LinearKeyframe(0, duration: delay)
                CubicKeyframe(1, duration: 0.22)
            }
        }
        .onAppear {
            isDealt = true
        }
    }
}

/// A translucent card for one of Spice's picks.
private struct SuggestionCard: View {
    let suggestion: DishSuggestion

    var body: some View {
        HStack(spacing: 12) {
            DishPhoto(imageName: suggestion.imageName)
                // The source photos are round crops; zoom in so the square thumbnail is filled.
                .scaleEffect(1.38)
                .frame(width: 68, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                if suggestion.isBestMatch {
                    Text("Best match")
                        .font(.jakarta(.semibold, size: 12, relativeTo: .caption))
                        .foregroundStyle(Color.chopBrandText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.chopMandarin.opacity(0.2), in: Capsule())
                        .padding(.bottom, 1)
                }

                Text(suggestion.title)
                    .font(.jakarta(.semibold, size: 19, relativeTo: .title3))
                    .foregroundStyle(Color.chopTextPrimary)

                Text(suggestion.priceText)
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)

                HStack(spacing: 6) {
                    SpiceBadge(size: 13)
                    Text(suggestion.reason)
                        .font(.jakarta(.semibold, size: 13, relativeTo: .footnote))
                }
                .foregroundStyle(Color.chopMandarinLight)
            }
            .lineLimit(1)

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: 328)
        .background {
            let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)

            if suggestion.isBestMatch {
                shape
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x5C2F1A), Color(hex: 0x38201A)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        shape.strokeBorder(Color.chopMandarin.opacity(0.85), lineWidth: 1.5)
                    }
                    // The best match breathes a soft mandarin glow.
                    .phaseAnimator([false, true]) { content, isBright in
                        content.shadow(color: .chopMandarin.opacity(isBright ? 0.45 : 0.15), radius: isBright ? 22 : 12)
                    } animation: { _ in
                        .easeInOut(duration: 1.8)
                    }
            } else {
                shape
                    .fill(Color(hex: 0x2B211D).opacity(0.92))
                    .overlay {
                        shape.strokeBorder(.white.opacity(0.1), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @Namespace var namespace

    ZStack {
        OnboardingBackground(style: .ember)
        PicksHeroView(suggestions: DishSuggestion.introSamples, spiceNamespace: namespace)
    }
}
