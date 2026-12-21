//
//  CraveHeroView.swift
//  Chopnow
//

import SwiftUI

/// O2 hero · "Say what you crave". The Spice orb listens to a spoken craving, thinks,
/// and settles into the Chopnow mark, on a loop, while dishes float around it.
struct CraveHeroView: View {
    let spiceNamespace: Namespace.ID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var orbState: SpiceOrbState = .idle
    @State private var typedCount = 0
    @State private var hasAppeared = false

    private static let phrase = "“Something spicy under 20k”"
    private static let orbCenter = CGPoint(x: 201, y: 179)

    /// A dish photo floating beside the orb. Positions are in the hero's 402 x 440 design space.
    private struct Bubble: Identifiable {
        let dish: Dish
        let center: CGPoint
        let diameter: CGFloat
        let bobDuration: Double
        var id: String { dish.id }
    }

    private let bubbles = [
        Bubble(dish: .rolex, center: CGPoint(x: 70, y: 86), diameter: 84, bobDuration: 2.6),
        Bubble(dish: .luwombo, center: CGPoint(x: 334, y: 64), diameter: 68, bobDuration: 3.1),
        Bubble(dish: .pilau, center: CGPoint(x: 71, y: 274), diameter: 62, bobDuration: 2.9),
        Bubble(dish: .muchomo, center: CGPoint(x: 334, y: 261), diameter: 88, bobDuration: 3.4)
    ]

    var body: some View {
        ZStack {
            SpiceOrbView(state: orbState)
                .frame(width: 236, height: 236)
                .matchedGeometryEffect(id: SpiceGeometryID.spice, in: spiceNamespace)
                .position(Self.orbCenter)

            ForEach(Array(bubbles.enumerated()), id: \.element.id) { index, bubble in
                bubbleView(bubble, index: index)
            }

            Text(caption)
                .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                .foregroundStyle(Color.chopTextSecondary)
                .contentTransition(.opacity)
                .animation(.easeInOut(duration: 0.3), value: orbState)
                .position(x: 201, y: 303)

            transcriptPill
                .position(x: 201, y: 346)
        }
        .frame(width: 402, height: 440)
        .onAppear {
            hasAppeared = true
        }
        .task {
            await runConversationLoop()
        }
    }

    private var caption: LocalizedStringResource {
        switch orbState {
        case .idle: "Tell Spice what you feel like"
        case .listening: "Spice is listening…"
        case .thinking, .speaking: "Finding your picks…"
        case .done: "Three picks ready"
        }
    }

    // MARK: - Floating dishes

    private func bubbleView(_ bubble: Bubble, index: Int) -> some View {
        // While Spice thinks, the dishes lean in toward the orb as if being gathered too.
        let isGathering = orbState == .thinking || orbState == .done
        let pull: CGFloat = isGathering ? 0.16 : 0
        let x = bubble.center.x + (Self.orbCenter.x - bubble.center.x) * pull
        let y = bubble.center.y + (Self.orbCenter.y - bubble.center.y) * pull

        // Neighbouring dishes turn in opposite directions, like plates on slow turntables.
        return SpinningDishPhoto(
            imageName: bubble.dish.imageName,
            secondsPerTurn: index.isMultiple(of: 2) ? 22 : -28
        )
            .frame(width: bubble.diameter, height: bubble.diameter)
            .clipShape(Circle())
            .overlay {
                Circle().strokeBorder(.white.opacity(0.22), lineWidth: 1.5)
            }
            .shadow(color: .black.opacity(0.45), radius: 14, y: 8)
            // Gentle endless bob, each dish at its own pace.
            .phaseAnimator([false, true]) { content, isUp in
                content.offset(y: reduceMotion ? 0 : (isUp ? -5 : 5))
            } animation: { _ in
                .easeInOut(duration: bubble.bobDuration)
            }
            .scaleEffect(hasAppeared ? (isGathering ? 0.92 : 1) : 0.3)
            .opacity(hasAppeared ? 1 : 0)
            .position(x: x, y: y)
            .animation(.spring(duration: 0.8, bounce: 0.3).delay(hasAppeared && !isGathering ? Double(index) * 0.08 : 0), value: hasAppeared)
            .animation(.spring(duration: 0.9, bounce: 0.25), value: isGathering)
            .accessibilityHidden(true)
    }

    // MARK: - Transcript

    private var transcriptPill: some View {
        HStack(spacing: 10) {
            VoiceWaveform(isActive: orbState == .listening)

            // The hidden full phrase reserves the space, so the pill does not resize while typing.
            Text(Self.phrase)
                .hidden()
                .overlay(alignment: .leading) {
                    Text(String(Self.phrase.prefix(typedCount)))
                        .lineLimit(1)
                        .fixedSize()
                }
                .font(.jakarta(.regular, size: 17, relativeTo: .body))
                .foregroundStyle(Color.chopTextPrimary)
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(.white.opacity(0.08), in: Capsule())
        .overlay {
            Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1)
        }
        .opacity(hasAppeared ? 1 : 0)
        .offset(y: hasAppeared ? 0 : 14)
        .animation(.spring(duration: 0.7, bounce: 0.2).delay(0.35), value: hasAppeared)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Example request: \(Self.phrase)"))
    }

    // MARK: - Loop

    /// Plays the listen, think, done sequence for as long as the page is on screen.
    private func runConversationLoop() async {
        do {
            try await Task.sleep(for: .seconds(1.1))
            while true {
                orbState = .listening
                for count in 1...Self.phrase.count {
                    typedCount = count
                    try await Task.sleep(for: .milliseconds(60))
                }
                try await Task.sleep(for: .seconds(1.0))

                orbState = .thinking
                try await Task.sleep(for: .seconds(2.2))

                orbState = .done
                try await Task.sleep(for: .seconds(2.6))

                orbState = .idle
                withAnimation(.easeOut(duration: 0.3)) {
                    typedCount = 0
                }
                try await Task.sleep(for: .seconds(1.6))
            }
        } catch {
            // The page was dismissed; stop the loop.
        }
    }
}

/// A row of mandarin bars that dance while Spice is listening and rest when it is not.
private struct VoiceWaveform: View {
    let isActive: Bool

    private let barCount = 6

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.14)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            HStack(spacing: 2.5) {
                ForEach(0..<barCount, id: \.self) { index in
                    Capsule()
                        .fill(LinearGradient.chopBrand)
                        .frame(width: 3, height: height(for: index, at: time))
                }
            }
            .frame(height: 22)
            .animation(.easeInOut(duration: 0.14), value: time)
        }
        .accessibilityHidden(true)
    }

    private func height(for index: Int, at time: TimeInterval) -> CGFloat {
        guard isActive else { return 5 }
        // Two out-of-step waves per bar read as speech rather than a regular pulse.
        let wave = sin(time * 7 + Double(index) * 1.7) * sin(time * 3.1 + Double(index) * 0.9)
        return 6 + 16 * abs(wave)
    }
}

/// A round dish photo that turns slowly about its centre.
private struct SpinningDishPhoto: View {
    let imageName: String
    /// Time for one full turn. Negative values turn anticlockwise.
    let secondsPerTurn: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the photo appeared, so it always starts upright.
    @State private var startDate = Date.now

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let turns = timeline.date.timeIntervalSince(startDate) / secondsPerTurn

            DishPhoto(imageName: imageName)
                // Only the fraction of a turn matters; this keeps the angle small and precise.
                .rotationEffect(.degrees(reduceMotion ? 0 : turns.truncatingRemainder(dividingBy: 1) * 360))
        }
    }
}

/// A dish photo that fills its frame. Slightly enlarged to hide the soft edge of the source image.
struct DishPhoto: View {
    let imageName: String

    var body: some View {
        Color.clear
            .overlay {
                Image(imageName)
                    .resizable()
                    .scaledToFill()
                    .scaleEffect(1.06)
            }
            .clipped()
    }
}

#Preview {
    @Previewable @Namespace var namespace

    ZStack {
        OnboardingBackground(style: .ember)
        CraveHeroView(spiceNamespace: namespace)
    }
}
