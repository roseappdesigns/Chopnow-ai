//
//  OrderHelpView.swift
//  Chopnow
//

import SwiftUI

/// R11 · Getting help with an order. Spice asks what went wrong and offers a way to fix it.
///
/// The conversation is scripted for now: no refund is made and no one is contacted.
struct OrderHelpView: View {
    let session: AppSession
    /// The order the person needs help with. Nil for general help.
    let orderID: Order.ID?
    let onClose: () -> Void

    private enum Problem: String, CaseIterable, Identifiable {
        case missingItem
        case arrivedCold
        case wrongOrder
        case riderIssue
        case chargedTwice

        var id: String { rawValue }

        var title: LocalizedStringResource {
            switch self {
            case .missingItem: "Missing item"
            case .arrivedCold: "Arrived cold"
            case .wrongOrder: "Wrong order"
            case .riderIssue: "Rider issue"
            case .chargedTwice: "Charged twice"
            }
        }
    }

    private enum Fix: Hashable {
        case refund
        case redelivery
        case person
    }

    @State private var problem: Problem?
    /// Extra detail the person typed and sent.
    @State private var sentNotes: [String] = []
    @State private var hasOffer = false
    @State private var fix: Fix?
    @State private var draft = ""
    @State private var hasAppeared = false
    @FocusState private var isFieldFocused: Bool

    /// What Spice offers back when food arrives in a poor state.
    private static let refundAmount = 5_000

    private var order: Order? {
        orderID.flatMap { session.order(withID: $0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            ModalTopBar(
                systemImage: "xmark",
                accessibilityLabel: "Close",
                title: order.map { Text("Help with #\(String($0.id))") } ?? Text("Help & support"),
                action: onClose
            )
            .padding(.horizontal, 16)

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if let order {
                            orderCard(order)
                                .staggeredEntrance(isVisible: hasAppeared, index: 0)
                        }

                        SpiceBubble(text: order == nil
                            ? String(localized: "Hi \(session.firstName). What can I help you with?")
                            : String(localized: "Sorry about that, \(session.firstName). What went wrong?"))
                            .staggeredEntrance(isVisible: hasAppeared, index: 2)

                        if problem == nil, order != nil {
                            problemChips
                                .staggeredEntrance(isVisible: hasAppeared, index: 3)
                        }

                        if let problem {
                            UserBubble(text: String(localized: problem.title))
                        }

                        ForEach(Array(sentNotes.enumerated()), id: \.offset) { _, note in
                            UserBubble(text: note)
                        }

                        if hasOffer {
                            offer
                        }

                        if let fix {
                            SpiceBubble(text: confirmation(of: fix))
                        }

                        Color.clear
                            .frame(height: 1)
                            .id("end")
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: scrollKey) {
                    withAnimation(.smooth(duration: 0.35)) {
                        proxy.scrollTo("end", anchor: .bottom)
                    }
                }
            }

            composer
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 7)
        }
        .background(OnboardingBackground(style: .ember))
        .preferredColorScheme(.dark)
        .onAppear {
            hasAppeared = true
        }
        .sensoryFeedback(.selection, trigger: scrollKey)
    }

    /// Changes whenever something is added to the conversation.
    private var scrollKey: Int {
        (problem == nil ? 0 : 1) + sentNotes.count + (hasOffer ? 1 : 0) + (fix == nil ? 0 : 1)
    }

    // MARK: - Order

    private func orderCard(_ order: Order) -> some View {
        HStack(spacing: 12) {
            DishPhoto(imageName: order.item.imageName)
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: order.title)
                    .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextPrimary)
                    .lineLimit(2)

                Text(verbatim: "\(order.item.kitchen) · \(order.total.ugx)")
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 8)

            Text(order.status.title)
                .fixedSize()
                .font(.jakarta(.semibold, size: 12, relativeTo: .caption))
                .foregroundStyle(order.isActive ? Color.chopGolden : Color.chopSuccess)
                .padding(.horizontal, 10)
                .frame(height: 24)
                .background((order.isActive ? Color.chopGolden : Color.chopSuccess).opacity(0.14), in: Capsule())
        }
        .padding(14)
        .chopCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Conversation

    private var problemChips: some View {
        // Chips wrap onto as many rows as they need.
        ViewThatFits(in: .horizontal) {
            chipRows(perRow: 5)
            chipRows(perRow: 3)
            chipRows(perRow: 2)
        }
        .padding(.leading, 34)
    }

    private func chipRows(perRow: Int) -> some View {
        let problems = Problem.allCases
        let rows = stride(from: 0, to: problems.count, by: perRow).map {
            Array(problems[$0..<min($0 + perRow, problems.count)])
        }

        return VStack(alignment: .leading, spacing: 8) {
            ForEach(rows, id: \.first?.id) { row in
                HStack(spacing: 8) {
                    ForEach(row) { problem in
                        ChoiceChip(title: problem.title, isSelected: false) {
                            choose(problem)
                        }
                    }
                }
            }
        }
    }

    private func choose(_ newProblem: Problem) {
        withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
            problem = newProblem
        }
        showOffer()
    }

    /// Spice "looks into it" for a moment, then offers a way to fix things.
    private func showOffer() {
        guard !hasOffer else { return }
        Task {
            try? await Task.sleep(for: .seconds(1.1))
            withAnimation(.spring(duration: 0.45, bounce: 0.2)) {
                hasOffer = true
            }
        }
    }

    @ViewBuilder
    private var offer: some View {
        if order != nil {
            SpiceBubble(text: String(localized: "Thanks for telling me. Pick what works for you:"))
                .transition(.scale(scale: 0.9, anchor: .topLeading).combined(with: .opacity))

            if fix == nil {
                VStack(spacing: 8) {
                    fixButton("Refund \(Self.refundAmount.ugx) to \(session.carrier == .mtn ? "MoMo" : "Airtel Money")", systemImage: "arrow.uturn.backward", fix: .refund)
                    fixButton("Free redelivery, hot", systemImage: "flame", fix: .redelivery)
                    fixButton("Talk to a person", systemImage: "person.wave.2", fix: .person)
                }
                .padding(.leading, 34)
                .transition(.opacity)
            }
        } else {
            SpiceBubble(text: String(localized: "Thanks. Our support team isn’t connected in this preview yet, so I can’t pass this on."))
                .transition(.scale(scale: 0.9, anchor: .topLeading).combined(with: .opacity))
        }
    }

    private func fixButton(_ title: LocalizedStringResource, systemImage: String, fix newFix: Fix) -> some View {
        Button {
            withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                fix = newFix
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.chopMandarinLight)
                    .frame(width: 24)

                Text(title)
                    .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextPrimary)

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.chopTextSecondary)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .chopCard(cornerRadius: 16)
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.97))
    }

    // These describe what will happen once support is connected; nothing is sent yet.
    private func confirmation(of fix: Fix) -> String {
        switch fix {
        case .refund:
            String(localized: "Noted: a \(Self.refundAmount.ugx) refund to \(session.walletLabel). Refunds aren’t connected in this preview, so no money has moved.")
        case .redelivery:
            String(localized: "Noted: a fresh, hot redelivery. Redelivery isn’t connected in this preview, so nothing has been sent.")
        case .person:
            String(localized: "Noted. Our support team isn’t connected in this preview yet, so no one has been contacted.")
        }
    }

    // MARK: - Composer

    private var composer: some View {
        HStack(spacing: 10) {
            TextField("Tell Spice more…", text: $draft, axis: .vertical)
                .font(.jakarta(.regular, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextPrimary)
                .lineLimit(1...4)
                .focused($isFieldFocused)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(.white.opacity(isFieldFocused ? 0.3 : 0.14), lineWidth: 1)
                }

            Button(action: send) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(LinearGradient.chopBrand, in: Circle())
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.92))
            .disabled(trimmedDraft.isEmpty)
            .opacity(trimmedDraft.isEmpty ? 0.45 : 1)
            .accessibilityLabel("Send")
        }
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func send() {
        guard !trimmedDraft.isEmpty else { return }
        withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
            sentNotes.append(trimmedDraft)
        }
        draft = ""
        showOffer()
    }
}

// MARK: - Bubbles

/// Something Spice says, with its orb beside it.
private struct SpiceBubble: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            SpiceBadge(size: 26)

            Text(verbatim: text)
                .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary)
                .lineSpacing(2)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .chopCard(cornerRadius: 18)

            Spacer(minLength: 40)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Spice: \(text)"))
    }
}

/// Something the person said.
private struct UserBubble: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.jakarta(.medium, size: 15, relativeTo: .subheadline))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(LinearGradient.chopBrand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.leading, 60)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .transition(.scale(scale: 0.8, anchor: .bottomTrailing).combined(with: .opacity))
            .accessibilityLabel(Text("You: \(text)"))
    }
}

#Preview {
    OrderHelpView(session: .sample(withPastOrder: true), orderID: 2481) {}
}
