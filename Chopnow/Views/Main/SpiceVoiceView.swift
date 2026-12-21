//
//  SpiceVoiceView.swift
//  Chopnow
//

import SwiftUI

/// R8 · Ordering by voice. Spice listens, works out the order and reads it back for a yes.
///
/// The conversation is scripted for now: nothing is recorded and no speech is recognised.
struct SpiceVoiceView: View {
    let session: AppSession
    let onClose: () -> Void
    /// The person said yes; go straight to payment.
    let onConfirm: (MenuItem) -> Void
    /// The person wants to change something; open the order to edit.
    let onChange: (MenuItem) -> Void

    private enum Phase: Int, Comparable {
        case listening
        case heard
        case thinking
        case speaking
        /// Spice has asked and is waiting for an answer.
        case waiting

        static func < (lhs: Phase, rhs: Phase) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    @State private var phase: Phase = .listening

    /// What Spice offers: the usual for someone who has ordered before, otherwise its top pick.
    private var item: MenuItem {
        session.usualOrder?.item ?? .pepperBeanStew
    }

    private var isUsual: Bool {
        session.usualOrder != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            ModalTopBar(systemImage: "xmark", accessibilityLabel: "Close", title: Text("Spice"), action: onClose)

            SpiceOrbView(state: orbState)
                .frame(width: 210, height: 210)
                .padding(.top, 4)

            Text(caption)
                .font(.jakarta(.medium, size: 14, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextSecondary)
                .id(phase)
                .transition(.blurReplace)

            VStack(spacing: 12) {
                if phase >= .heard {
                    Text(isUsual ? "Order my usual" : "Something spicy for lunch")
                        .font(.jakarta(.medium, size: 16, relativeTo: .body))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(LinearGradient.chopBrand, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .transition(.scale(scale: 0.8, anchor: .bottomTrailing).combined(with: .opacity))
                        .accessibilityLabel(Text("You said: \(Text(isUsual ? "Order my usual" : "Something spicy for lunch"))"))
                }

                if phase >= .speaking {
                    offerCard
                        .transition(.scale(scale: 0.92, anchor: .topLeading).combined(with: .opacity))
                }
            }
            .padding(.top, 20)

            Spacer(minLength: 12)

            Waveform(isActive: phase == .listening || phase == .speaking)
                .frame(height: 36)
                .padding(.bottom, 10)
                .animation(.easeInOut(duration: 0.3), value: phase)

            Text("Voice ordering is a preview. Spice can’t hear you yet.")
                .font(.jakarta(.regular, size: 12, relativeTo: .caption))
                .foregroundStyle(Color.chopTextSecondary.opacity(0.8))
                .padding(.bottom, 22)
        }
        .padding(.horizontal, 16)
        .background(OnboardingBackground(style: .ember))
        .task {
            await converse()
        }
        .sensoryFeedback(.impact(weight: .light), trigger: phase)
    }

    private var orbState: SpiceOrbState {
        switch phase {
        case .listening, .heard: .listening
        case .thinking: .thinking
        case .speaking: .speaking
        case .waiting: .idle
        }
    }

    private var caption: LocalizedStringResource {
        switch phase {
        case .listening, .heard: "Listening…"
        case .thinking: "Thinking…"
        case .speaking: "Speaking…"
        case .waiting: "Over to you"
        }
    }

    /// Plays the sample conversation.
    private func converse() async {
        do {
            try await Task.sleep(for: .seconds(1.6))
            withAnimation(.spring(duration: 0.45, bounce: 0.25)) { phase = .heard }
            try await Task.sleep(for: .seconds(0.9))
            withAnimation(.smooth(duration: 0.3)) { phase = .thinking }
            try await Task.sleep(for: .seconds(1.4))
            withAnimation(.spring(duration: 0.5, bounce: 0.2)) { phase = .speaking }
            try await Task.sleep(for: .seconds(3))
            withAnimation(.smooth(duration: 0.3)) { phase = .waiting }
        } catch {
            // The screen was closed; stop.
        }
    }

    // MARK: - Offer

    private var offerCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                DishPhoto(imageName: item.imageName)
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: [item.name, item.extra?.lowercased()].compactMap { $0 }.joined(separator: " + "))
                        .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                        .foregroundStyle(Color.chopTextPrimary)
                        .lineLimit(2)

                    Text(verbatim: "\(item.kitchen) · \(item.minutes) min · \(item.total.ugx)")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }

            HStack(alignment: .top, spacing: 10) {
                SpiceBadge(size: 22)

                Text("To \(session.placeName), paid with \(session.walletLabel). Shall I send the prompt?")
                    .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextPrimary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 14)

            HStack(spacing: 10) {
                SecondaryButton(title: Text("Change")) {
                    onChange(item)
                }

                PrimaryButton(title: "Yes, send it") {
                    onConfirm(item)
                }
            }
            .padding(.top, 16)
        }
        .padding(16)
        .chopCard()
    }
}

/// A row of bars that ripple while someone is talking and rest when no one is.
private struct Waveform: View {
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let barCount = 27

    var body: some View {
        TimelineView(.animation(paused: !isActive || reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            HStack(spacing: 4) {
                ForEach(0..<Self.barCount, id: \.self) { index in
                    Capsule()
                        .fill(LinearGradient.chopBrand)
                        .frame(width: 3, height: height(of: index, at: time))
                }
            }
            .frame(maxHeight: .infinity)
        }
        .opacity(isActive ? 1 : 0.4)
        .animation(.easeInOut(duration: 0.3), value: isActive)
        .accessibilityHidden(true)
    }

    private func height(of index: Int, at time: TimeInterval) -> CGFloat {
        guard isActive, !reduceMotion else { return 5 }
        let position = Double(index)
        // Two waves at different speeds, tallest in the middle of the row.
        let wave = sin(time * 6.5 + position * 0.55) * 0.5 + sin(time * 3.7 - position * 0.9) * 0.5
        let middle = 1 - abs(position - Double(Self.barCount - 1) / 2) / Double(Self.barCount) * 1.4
        return 5 + 28 * abs(wave) * middle
    }
}

#Preview("First order") {
    SpiceVoiceView(session: .sample(), onClose: {}, onConfirm: { _ in }, onChange: { _ in })
        .preferredColorScheme(.dark)
}

#Preview("Usual") {
    SpiceVoiceView(session: .sample(withPastOrder: true), onClose: {}, onConfirm: { _ in }, onChange: { _ in })
        .preferredColorScheme(.dark)
}
