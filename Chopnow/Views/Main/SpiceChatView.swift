//
//  SpiceChatView.swift
//  Chopnow
//

import SwiftUI

/// Typed chat with Spice. Opened from the "Ask Spice" bar: the person types what they feel
/// like and Spice answers with dishes they can order straight from the conversation.
struct SpiceChatView: View {
    let session: AppSession
    let conversation: SpiceConversation
    /// Something to ask straight away, e.g. from a suggestion tapped elsewhere.
    var initialText: String?
    let onClose: () -> Void
    /// Opens another part of the app.
    let open: (MainRoute) -> Void

    @State private var draft = ""
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            ModalTopBar(systemImage: "xmark", accessibilityLabel: "Close", title: Text("Ask Spice"), action: onClose)
                .padding(.horizontal, 16)

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        // The newest messages matter most, so open at the end.
                        ForEach(conversation.messages) { message in
                            row(message)
                                .transition(.scale(scale: 0.9, anchor: message.isFromSpice ? .topLeading : .bottomTrailing).combined(with: .opacity))
                        }

                        if conversation.isThinking {
                            thinkingRow
                                .transition(.opacity)
                        }

                        Color.clear
                            .frame(height: 1)
                            .id("end")
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .animation(.spring(duration: 0.45, bounce: 0.2), value: conversation.messages.count)
                    .animation(.smooth(duration: 0.25), value: conversation.isThinking)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .defaultScrollAnchor(.bottom)
                .onChange(of: conversation.messages.count) {
                    scrollToEnd(proxy)
                }
                .onChange(of: conversation.isThinking) {
                    scrollToEnd(proxy)
                }
            }

            suggestions
                .padding(.top, 6)

            MessageComposer(placeholder: "Type what you feel like…", text: $draft, isFocused: $isFieldFocused) {
                send(draft)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
        }
        .background(OnboardingBackground(style: .ember))
        .preferredColorScheme(.dark)
        .orderBanner(session: session) { orderID in
            open(.tracking(orderID))
        }
        .onAppear {
            conversation.greet()
            // Start a carried-on conversation at its latest message.
            // (`defaultScrollAnchor` below keeps the view pinned to the end.)
            if let initialText, !initialText.isEmpty {
                send(initialText)
            } else {
                // Typing is the point of this screen, so bring the keyboard up.
                isFieldFocused = true
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: conversation.messages.count)
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        withAnimation(.smooth(duration: 0.35)) {
            proxy.scrollTo("end", anchor: .bottom)
        }
    }

    private func send(_ text: String) {
        draft = ""
        Task {
            guard let reply = await conversation.send(text) else { return }
            if let item = reply.confirmedItem {
                // Let the "on it" line land before the order opens.
                try? await Task.sleep(for: .seconds(0.7))
                open(.order(item, skipConfirm: false))
            }
        }
    }

    // MARK: - Messages

    @ViewBuilder
    private func row(_ message: SpiceMessage) -> some View {
        if message.isFromSpice {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    SpiceBadge(size: 26)

                    Text(verbatim: message.text)
                        .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopTextPrimary)
                        .lineSpacing(2)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .chopCard(cornerRadius: 18)

                    Spacer(minLength: 24)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text("Spice: \(message.text)"))

                ForEach(message.items) { item in
                    DishRow(session: session, item: item) {
                        open(.order(item, skipConfirm: false))
                    }
                    .padding(.leading, 34)
                }

                if !message.actions.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(message.actions, id: \.self) { action in
                            ChoiceChip(title: action.title, isSelected: true) {
                                perform(action)
                            }
                        }
                    }
                    .padding(.leading, 34)
                }
            }
        } else {
            Text(verbatim: message.text)
                .font(.jakarta(.medium, size: 15, relativeTo: .subheadline))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(LinearGradient.chopBrand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .padding(.leading, 60)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityLabel(Text("You: \(message.text)"))
        }
    }

    private func perform(_ action: SpiceAction) {
        switch action {
        case .track(let id): open(.tracking(id))
        case .help(let id): open(.help(id))
        case .browseMenu: open(.menu)
        }
    }

    /// Spice's orb, thinking, while an answer is on its way.
    private var thinkingRow: some View {
        HStack(spacing: 8) {
            SpiceOrbView(state: .thinking, sparkCount: 48, sparkScale: 2.0)
                .frame(width: 76, height: 76)
                .frame(width: 26, height: 26)

            Text("Thinking…")
                .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextSecondary)
        }
        .frame(height: 30)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Suggestions

    private var suggestions: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(conversation.suggestions, id: \.self) { suggestion in
                    ChoiceChip(verbatim: suggestion, isSelected: false) {
                        send(suggestion)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }
}

#Preview {
    @Previewable @State var session = AppSession.sample(withPastOrder: true)

    SpiceChatView(
        session: session,
        conversation: SpiceConversation(session: session),
        initialText: "Something spicy under 16k",
        onClose: {},
        open: { _ in }
    )
}
