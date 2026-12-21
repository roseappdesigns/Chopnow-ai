//
//  SplashView.swift
//  Chopnow
//

import SwiftUI

/// O1 · Splash. Sparks gather into the Chopnow mark, then the wordmark and tagline arrive.
struct SplashView: View {
    /// Shared with the intro so the orb can travel from the logo into the first page.
    let spiceNamespace: Namespace.ID
    /// Called when the splash choreography has finished.
    let onFinished: () -> Void

    @State private var orbState: SpiceOrbState = .thinking
    @State private var showsWordmark = false
    @State private var showsTagline = false

    var body: some View {
        ZStack {
            lockup

            if showsTagline {
                Text("Crave it. Discover it. Chopnow.")
                    .font(.jakarta(.medium, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 56)
                    .transition(.opacity.combined(with: .offset(y: 12)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            await runChoreography()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Chopnow. Crave it. Discover it.")
    }

    /// The mark and wordmark, centred as one unit.
    private var lockup: some View {
        // The mark starts large and alone, then shrinks to sit beside the wordmark.
        let markSide: CGFloat = showsWordmark ? 50 : 116

        return HStack(spacing: 8) {
            Color.clear
                .frame(width: markSide, height: markSide)
                .overlay {
                    // The orb is three times the mark's size, so it overflows this slot on purpose.
                    SpiceOrbView(state: orbState, palette: .light)
                        .frame(width: markSide * Self.orbToMarkRatio, height: markSide * Self.orbToMarkRatio)
                        .matchedGeometryEffect(id: SpiceGeometryID.spice, in: spiceNamespace)
                        .allowsHitTesting(false)
                }

            if showsWordmark {
                SplashWordmark()
                    .transition(.opacity)
            }
        }
    }

    /// The orb view is four orb units wide and the mark spans 1.32 of them.
    private static let orbToMarkRatio = 4 / (SpiceOrbEngine.markHalfSize * 2)

    private func runChoreography() async {
        do {
            // Sparks fly in and swirl tight…
            try await Task.sleep(for: .seconds(1.2))
            // …then settle into the mark.
            orbState = .done
            try await Task.sleep(for: .seconds(1.25))
            withAnimation(.spring(duration: 0.8, bounce: 0.2)) {
                showsWordmark = true
            }
            try await Task.sleep(for: .seconds(0.55))
            withAnimation(.easeOut(duration: 0.7)) {
                showsTagline = true
            }
            try await Task.sleep(for: .seconds(1.5))
            onFinished()
        } catch {
            // The view went away before the splash finished; nothing left to do.
        }
    }
}

/// "Chopnow", with each letter rising into place one after another.
private struct SplashWordmark: View {
    /// Flipped when the wordmark appears, which plays each letter's keyframes once.
    @State private var isRevealed = false

    private struct LetterMotion {
        var offsetY: CGFloat = 26
        var opacity = 0.0
        var blur: CGFloat = 6
    }

    private struct Letter: Identifiable {
        let id: Int
        let character: String
        let color: Color
    }

    /// "Chop" in white, "now" in ink.
    private let letters: [Letter] = Array("Chopnow").enumerated().map { index, character in
        Letter(id: index, character: String(character), color: index < 4 ? .white : .chopInk)
    }

    var body: some View {
        HStack(spacing: -1.2) {
            ForEach(letters) { letter in
                let delay = 0.05 + Double(letter.id) * 0.045

                KeyframeAnimator(initialValue: LetterMotion(), trigger: isRevealed) { motion in
                    Text(letter.character)
                        .font(.jakarta(.extraBold, size: 42, relativeTo: .largeTitle))
                        .foregroundStyle(letter.color)
                        .offset(y: motion.offsetY)
                        .opacity(motion.opacity)
                        .blur(radius: motion.blur)
                } keyframes: { _ in
                    KeyframeTrack(\.offsetY) {
                        LinearKeyframe(26, duration: delay)
                        SpringKeyframe(0, duration: 0.6, spring: .bouncy(duration: 0.5, extraBounce: 0.1))
                    }
                    KeyframeTrack(\.opacity) {
                        LinearKeyframe(0, duration: delay)
                        CubicKeyframe(1, duration: 0.3)
                    }
                    KeyframeTrack(\.blur) {
                        LinearKeyframe(6, duration: delay)
                        CubicKeyframe(0, duration: 0.35)
                    }
                }
            }
        }
        .fixedSize()
        .onAppear {
            isRevealed = true
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @Namespace var namespace

    ZStack {
        OnboardingBackground(style: .brand)
        SplashView(spiceNamespace: namespace) {}
    }
}
