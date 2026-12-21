//
//  SpiceOrbView.swift
//  Chopnow
//

import SwiftUI

/// The Spice orb: a cloud of sparks that regroups as Spice listens, thinks and answers,
/// and gathers into the Chopnow mark when it is done.
///
/// The view is square. Sparks and their halo use the whole frame, and the mark takes up
/// the middle third, so give it roughly three times the size you want the mark to be.
struct SpiceOrbView: View {
    var state: SpiceOrbState
    var palette: SpiceOrbPalette = .ember
    /// Number of always-visible sparks. Use around 40 for small sizes.
    var sparkCount = 120
    /// Multiplies spark sizes. Raise it for small orbs so the sparks stay visible.
    var sparkScale = 1.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var engine = SpiceOrbEngine()

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)

            ZStack {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        engine.advance(
                            to: timeline.date,
                            state: state,
                            sparkCount: sparkCount,
                            reduceMotion: reduceMotion
                        )
                        engine.draw(in: &context, size: size, palette: palette, sparkScale: sparkScale)
                    }
                }

                mark(side: side)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityElement()
        .accessibilityLabel("Spice")
        .accessibilityValue(Text(state.accessibilityDescription))
    }

    /// The Chopnow mark, which fades in once the sparks have settled into its shape.
    private func mark(side: CGFloat) -> some View {
        // The view is four orb units wide; the mark spans `markHalfSize` units either side of centre.
        let markSide = side / 4 * SpiceOrbEngine.markHalfSize * 2
        let isDone = state == .done

        return LinearGradient(colors: palette.mark, startPoint: .top, endPoint: .bottom)
            .mask {
                Image(.spiceMark)
                    .resizable()
                    .scaledToFit()
            }
            .frame(width: markSide, height: markSide)
            .opacity(isDone ? 1 : 0)
            .scaleEffect(isDone ? 1 : 0.9)
            .animation(
                isDone ? .easeOut(duration: 0.4).delay(0.5) : .easeIn(duration: 0.22),
                value: isDone
            )
            .accessibilityHidden(true)
    }
}

#Preview("States") {
    @Previewable @State var state: SpiceOrbState = .idle

    VStack(spacing: 24) {
        SpiceOrbView(state: state)
            .frame(width: 260, height: 260)

        Picker("State", selection: $state) {
            Text("Idle").tag(SpiceOrbState.idle)
            Text("Listen").tag(SpiceOrbState.listening)
            Text("Think").tag(SpiceOrbState.thinking)
            Text("Speak").tag(SpiceOrbState.speaking)
            Text("Done").tag(SpiceOrbState.done)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.chopCanvas)
    .preferredColorScheme(.dark)
}
