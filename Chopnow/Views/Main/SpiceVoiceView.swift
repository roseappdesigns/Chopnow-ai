//
//  SpiceVoiceView.swift
//  Chopnow
//

import SwiftUI

/// R8 · Ordering by voice. Spice listens through the microphone, works out the order and
/// reads it back for a yes.
struct SpiceVoiceView: View {
    let session: AppSession
    let conversation: SpiceConversation
    let onClose: () -> Void
    /// Switches to typed chat.
    let onType: () -> Void
    /// Orders a dish. `skipConfirm` is true when the person has already said yes.
    let onOrder: (MenuItem, _ skipConfirm: Bool) -> Void
    /// Opens another part of the app.
    let open: (MainRoute) -> Void

    private enum Phase {
        /// Waiting for the person to tap the microphone.
        case ready
        case listening
        case thinking
        /// Spice has answered and is waiting for the person.
        case answered
    }

    @State private var phase: Phase = .ready
    @State private var listener = SpeechListener()
    /// What the person said in the current turn.
    @State private var heard = ""
    @State private var reply: SpiceReply?
    @State private var turn: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            topBar

            SpiceOrbView(state: orbState)
                .frame(width: 190, height: 190)
                .padding(.top, -4)

            Text(caption)
                .font(.jakarta(.medium, size: 14, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextSecondary)
                .id(caption.key)
                .transition(.blurReplace)

            ScrollView {
                VStack(spacing: 12) {
                    if !spokenText.isEmpty {
                        Text(verbatim: spokenText)
                            .font(.jakarta(.medium, size: 16, relativeTo: .body))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .background(LinearGradient.chopBrand, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.leading, 40)
                            .transition(.scale(scale: 0.8, anchor: .bottomTrailing).combined(with: .opacity))
                            .accessibilityLabel(Text("You said: \(spokenText)"))
                    }

                    if phase == .answered, let reply {
                        answer(reply)
                            .transition(.scale(scale: 0.92, anchor: .top).combined(with: .opacity))
                    }

                    if let problem = listener.problem, phase == .ready {
                        problemCard(problem)
                            .transition(.opacity)
                    }

                    // Things to say, which also work as taps when talking is not possible.
                    if phase == .ready, reply == nil {
                        tryAsking
                            .transition(.opacity)
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 8)
                .animation(.spring(duration: 0.45, bounce: 0.2), value: phase)
                .animation(.smooth(duration: 0.2), value: spokenText)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)

            Waveform(isActive: phase == .listening)
                .frame(height: 30)
                .padding(.top, 4)

            micButton
                .padding(.top, 8)
                // Clear of the raised Spice button in the tab bar below.
                .padding(.bottom, 40)
        }
        .padding(.horizontal, 16)
        .task {
            // Start listening as soon as the screen opens, as the Spice button promises.
            startTurn()
        }
        .onDisappear {
            turn?.cancel()
            listener.stop()
        }
        .sensoryFeedback(.impact(weight: .light), trigger: phase)
    }

    // MARK: - Top bar

    private var topBar: some View {
        ZStack {
            Text("Spice")
                .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                .foregroundStyle(Color.chopTextPrimary)

            HStack {
                GlassIconButton(systemImage: "xmark", accessibilityLabel: "Close", action: onClose)
                Spacer()
                GlassIconButton(systemImage: "keyboard", accessibilityLabel: "Type instead", action: onType)
            }
        }
    }

    // MARK: - State

    private var orbState: SpiceOrbState {
        switch phase {
        case .ready: .idle
        case .listening: .listening
        case .thinking: .thinking
        case .answered: .speaking
        }
    }

    private var caption: LocalizedStringResource {
        switch phase {
        case .ready: listener.problem == nil ? "Tap the microphone to talk" : "I can’t hear you"
        case .listening: "Listening…"
        case .thinking: "Thinking…"
        case .answered: "Over to you"
        }
    }

    /// The words on screen for this turn: live while listening, then what was heard.
    private var spokenText: String {
        phase == .listening ? listener.transcript : heard
    }

    // MARK: - Turns

    private func startTurn() {
        turn?.cancel()
        turn = Task {
            heard = ""
            phase = .listening
            guard let said = await listener.listenForOneTurn(), !Task.isCancelled else {
                if phase == .listening {
                    phase = .ready
                }
                return
            }
            await respond(to: said)
        }
    }

    /// Answers something the person said, or tapped in place of saying it.
    private func respond(to text: String) async {
        heard = text
        reply = nil
        phase = .thinking
        guard let answer = await conversation.send(text), !Task.isCancelled else {
            phase = .ready
            return
        }
        reply = answer
        phase = .answered
        if let item = answer.confirmedItem {
            try? await Task.sleep(for: .seconds(0.8))
            handOff(item, skipConfirm: true)
        }
    }

    /// Passes a dish on to ordering and clears the offer, so it cannot be sent a second time.
    private func handOff(_ item: MenuItem, skipConfirm: Bool) {
        onOrder(item, skipConfirm)
        reply = nil
        heard = ""
        phase = .ready
    }

    private func say(_ text: String) {
        turn?.cancel()
        listener.stop()
        turn = Task {
            await respond(to: text)
        }
    }

    // MARK: - Answer

    private func answer(_ reply: SpiceReply) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let item = reply.items.first {
                HStack(spacing: 12) {
                    DishPhoto(imageName: item.imageName)
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: item.fullName)
                            .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                            .foregroundStyle(Color.chopTextPrimary)
                            .lineLimit(2)

                        Text(verbatim: "\(item.kitchen) · \(item.minutes) min · \(item.price.ugx)")
                            .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                            .foregroundStyle(Color.chopTextSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }

                    Spacer(minLength: 4)

                    SaveButton(session: session, item: item)
                }
                .padding(.bottom, 14)
            }

            HStack(alignment: .top, spacing: 10) {
                SpiceBadge(size: 22)

                Text(verbatim: reply.text)
                    .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextPrimary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let item = reply.items.first, reply.confirmedItem == nil {
                HStack(spacing: 10) {
                    SecondaryButton(title: Text("Change")) {
                        handOff(item, skipConfirm: false)
                    }

                    PrimaryButton(title: "Yes, send it") {
                        handOff(item, skipConfirm: true)
                    }
                }
                .padding(.top, 16)
            }

            if !reply.actions.isEmpty {
                HStack(spacing: 8) {
                    ForEach(reply.actions, id: \.self) { action in
                        ChoiceChip(title: action.title, isSelected: true) {
                            switch action {
                            case .track(let id): open(.tracking(id))
                            case .help(let id): open(.help(id))
                            case .browseMenu: open(.menu)
                            }
                        }
                    }
                }
                .padding(.top, 14)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .chopCard()
    }

    /// Things to say, which can also be tapped.
    private var tryAsking: some View {
        VStack(spacing: 10) {
            Text(listener.problem == nil ? "Try saying" : "Or tap one of these")
                .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                .foregroundStyle(Color.chopTextSecondary)

            ForEach(conversation.suggestions.prefix(3), id: \.self) { suggestion in
                ChoiceChip(verbatim: "“\(suggestion)”", isSelected: false) {
                    say(suggestion)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private func problemCard(_ problem: SpeechListener.Problem) -> some View {
        VStack(spacing: 14) {
            SpiceNote(text: problem == .notAllowed
                ? String(localized: "I need the microphone and speech recognition to hear you. You can allow them in Settings, or type to me instead.")
                : String(localized: "Speech recognition isn’t available on this device right now. Type to me instead."))

            PrimaryButton(title: "Type instead", action: onType)
        }
    }

    // MARK: - Microphone

    private var micButton: some View {
        Button {
            if phase == .listening {
                turn?.cancel()
                listener.stop()
                phase = .ready
            } else {
                startTurn()
            }
        } label: {
            Image(systemName: phase == .listening ? "stop.fill" : "mic.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(LinearGradient.chopBrand, in: Circle())
                .overlay {
                    Circle().strokeBorder(.white.opacity(phase == .listening ? 0.9 : 0.25), lineWidth: phase == .listening ? 2 : 1)
                }
                .shadow(color: .chopMandarin.opacity(0.5), radius: 14, y: 4)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.92))
        .disabled(phase == .thinking)
        .opacity(phase == .thinking ? 0.5 : 1)
        .accessibilityLabel(phase == .listening ? "Stop listening" : "Talk to Spice")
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
        .opacity(isActive ? 1 : 0.35)
        .animation(.easeInOut(duration: 0.3), value: isActive)
        .accessibilityHidden(true)
    }

    private func height(of index: Int, at time: TimeInterval) -> CGFloat {
        guard isActive, !reduceMotion else { return 5 }
        let position = Double(index)
        // Two waves at different speeds, tallest in the middle of the row.
        let wave = sin(time * 6.5 + position * 0.55) * 0.5 + sin(time * 3.7 - position * 0.9) * 0.5
        let middle = 1 - abs(position - Double(Self.barCount - 1) / 2) / Double(Self.barCount) * 1.4
        return 5 + 22 * abs(wave) * middle
    }
}

#Preview {
    @Previewable @State var session = AppSession.sample(withPastOrder: true)

    ZStack {
        OnboardingBackground(style: .ember)
        SpiceVoiceView(
            session: session,
            conversation: SpiceConversation(session: session),
            onClose: {},
            onType: {},
            onOrder: { _, _ in },
            open: { _ in }
        )
    }
    .preferredColorScheme(.dark)
}
