//
//  PaymentApprovalView.swift
//  Chopnow
//

import SwiftUI

/// N3 · "Approve on your phone". Waits while the person enters their mobile money PIN in
/// the network's own prompt, showing how long the prompt stays open and what happens next.
struct PaymentApprovalView: View {
    let session: AppSession
    let item: MenuItem
    let service: any PaymentServicing
    let onBack: () -> Void
    let onPayAnotherWay: () -> Void
    let onApproved: () -> Void

    private enum Phase {
        case waiting
        case approved
        /// The prompt closed, was declined or could not be sent.
        case failed
    }

    @State private var phase: Phase = .waiting
    /// When the current prompt was sent. Changing it sends a new prompt.
    @State private var sentAt = Date.now
    @State private var hasAppeared = false

    /// The network the prompt goes through.
    private var carrier: MobileCarrier {
        session.payment.carrier ?? .mtn
    }

    /// How long the network keeps its prompt open, in seconds.
    private static let promptWindow = 120.0
    /// How long before another prompt can be sent, in seconds.
    private static let resendDelay = 30.0

    var body: some View {
        VStack(spacing: 0) {
            ModalTopBar(title: Text("Payment"), action: onBack)

            ScrollView {
                VStack(spacing: 0) {
                    SpiceOrbView(state: phase == .approved ? .done : .thinking)
                        .frame(width: 150, height: 150)
                        .padding(.top, -6)

                    Text(title)
                        .font(.jakarta(.bold, size: 26, relativeTo: .title))
                        .foregroundStyle(Color.chopTextPrimary)
                        .multilineTextAlignment(.center)
                        .contentTransition(.opacity)

                    Text("Open the \(carrier.walletName) prompt on \(session.payment.maskedPhone) and enter your PIN to pay.")
                        .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopTextSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .padding(.horizontal, 12)
                        .padding(.top, 8)

                    TimelineView(.periodic(from: sentAt, by: 1)) { timeline in
                        progressCard(elapsed: timeline.date.timeIntervalSince(sentAt))
                    }
                    .padding(.top, 20)
                    .staggeredEntrance(isVisible: hasAppeared, index: 2)

                    amountCard
                        .padding(.top, 12)
                        .staggeredEntrance(isVisible: hasAppeared, index: 4)

                    SpiceNote(text: noPromptHint)
                        .padding(.top, 12)
                        .staggeredEntrance(isVisible: hasAppeared, index: 6)
                }
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)

            TimelineView(.periodic(from: sentAt, by: 1)) { timeline in
                buttons(elapsed: timeline.date.timeIntervalSince(sentAt))
            }
            .padding(.bottom, 7)
        }
        .padding(.horizontal, 16)
        .onAppear {
            hasAppeared = true
        }
        // One prompt per `sentAt`; resending starts this again.
        .task(id: sentAt) {
            await collect()
        }
        .sensoryFeedback(.success, trigger: phase == .approved)
        .animation(.smooth(duration: 0.35), value: phase)
    }

    private var title: LocalizedStringResource {
        switch phase {
        case .waiting: "Approve on your phone"
        case .approved: "Payment approved"
        case .failed: "The prompt closed"
        }
    }

    private var noPromptHint: String {
        switch carrier {
        case .mtn: String(localized: "No prompt? Dial *165*8# and approve it under My approvals.")
        case .airtel: String(localized: "No prompt? Open Airtel Money and check your pending approvals.")
        }
    }

    // MARK: - Payment

    private func collect() async {
        phase = .waiting
        do {
            try await service.collect(amount: item.total, from: AccountViewModel.countryCode + session.payment.id)
            phase = .approved
            // Let the ticks land before moving on.
            try await Task.sleep(for: .seconds(1.3))
            onApproved()
        } catch is CancellationError {
            // The screen closed or a new prompt was sent.
        } catch {
            phase = .failed
        }
    }

    // MARK: - Progress

    private func progressCard(elapsed: TimeInterval) -> some View {
        let remaining = max(Self.promptWindow - elapsed, 0)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                CountdownRing(remaining: remaining, total: Self.promptWindow, isDone: phase == .approved)

                VStack(alignment: .leading, spacing: 8) {
                    statusPill(remaining: remaining)

                    Text("The prompt stays open for 2 minutes. Keep this screen open.")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)
                .padding(.vertical, 14)

            VStack(spacing: 12) {
                StepRow(
                    title: String(localized: "Prompt sent to \(session.payment.maskedPhone)"),
                    trailing: sentAt.formatted(date: .omitted, time: .shortened),
                    state: .done
                )
                StepRow(
                    title: String(localized: "Enter your \(carrier == .mtn ? "MoMo" : "Airtel Money") PIN"),
                    trailing: phase == .approved ? String(localized: "Done") : String(localized: "Now"),
                    state: phase == .approved ? .done : .current
                )
                StepRow(
                    title: String(localized: "\(item.kitchen) starts cooking"),
                    trailing: String(localized: "Next"),
                    state: phase == .approved ? .current : .upcoming
                )
            }
        }
        .padding(16)
        .chopCard()
    }

    private func statusPill(remaining: TimeInterval) -> some View {
        let text: LocalizedStringResource = switch phase {
        case .approved: "Approved"
        case .failed: "Not approved"
        case .waiting: remaining > 0 ? "Waiting for your PIN" : "Prompt timed out"
        }
        let color = phase == .approved ? Color.chopSuccess : Color.chopGolden

        return HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)

            Text(text)
                .font(.jakarta(.semibold, size: 13, relativeTo: .footnote))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(color.opacity(0.14), in: Capsule())
    }

    // MARK: - Amount

    private var amountCard: some View {
        HStack(spacing: 12) {
            PaymentTile(method: session.payment, size: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: session.payment.label)
                    .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextPrimary)

                Text("To CHOPNOW LTD")
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                Text(verbatim: item.total.ugx)
                    .font(.jakarta(.bold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Color.chopTextPrimary)

                Text("Food + delivery")
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
            }
        }
        .padding(14)
        .chopCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Buttons

    private func buttons(elapsed: TimeInterval) -> some View {
        let wait = max(Self.resendDelay - elapsed, 0)
        let canResend = phase != .approved && (wait <= 0 || phase == .failed)

        return HStack(spacing: 10) {
            SecondaryButton(title: Text("Pay another way"), isEnabled: phase != .approved, action: onPayAnotherWay)

            SecondaryButton(
                title: canResend || phase == .approved
                    ? Text("Resend")
                    : Text("Resend \(Text("in \(Duration.seconds(wait.rounded(.up)).formatted(.time(pattern: .minuteSecond)))").foregroundStyle(Color.chopTextSecondary).font(.jakarta(.regular, size: 13, relativeTo: .footnote)))"),
                isEnabled: canResend
            ) {
                sentAt = .now
            }
        }
    }
}

/// A ring that empties as the prompt's time runs out, with the time left in the middle.
private struct CountdownRing: View {
    let remaining: TimeInterval
    let total: TimeInterval
    let isDone: Bool

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.12), lineWidth: 5)

            Circle()
                .trim(from: 0, to: isDone ? 1 : remaining / total)
                .stroke(
                    isDone ? AnyShapeStyle(Color.chopSuccess) : AnyShapeStyle(LinearGradient.chopBrand),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: remaining)

            if isDone {
                Image(systemName: "checkmark")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.chopSuccess)
                    .transition(.scale.combined(with: .opacity))
            } else {
                Text(Duration.seconds(remaining.rounded(.up)).formatted(.time(pattern: .minuteSecond)))
                    .font(.jakarta(.bold, size: 17, relativeTo: .headline))
                    .monospacedDigit()
                    .foregroundStyle(Color.chopTextPrimary)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.default, value: remaining)
            }
        }
        .frame(width: 68, height: 68)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Time left to approve")
        .accessibilityValue(Text(Duration.seconds(remaining.rounded(.up)).formatted(.time(pattern: .minuteSecond))))
    }
}

/// One line of the payment timeline.
private struct StepRow: View {
    enum State {
        case done
        case current
        case upcoming
    }

    let title: String
    let trailing: String
    let state: State

    var body: some View {
        HStack(spacing: 12) {
            marker
                .frame(width: 20, height: 20)

            Text(verbatim: title)
                .font(.jakarta(state == .current ? .semibold : .regular, size: 15, relativeTo: .subheadline))
                .foregroundStyle(state == .upcoming ? Color.chopTextSecondary : Color.chopTextPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Spacer(minLength: 8)

            Text(verbatim: trailing)
                .font(.jakarta(state == .current ? .semibold : .regular, size: 13, relativeTo: .footnote))
                .foregroundStyle(state == .current ? Color.chopGolden : Color.chopTextSecondary)
        }
        .animation(.smooth(duration: 0.3), value: state)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var marker: some View {
        switch state {
        case .done:
            Circle()
                .fill(Color.chopSuccess.opacity(0.2))
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.chopSuccess)
                }
                .transition(.scale.combined(with: .opacity))
        case .current:
            Circle()
                .fill(Color.chopGolden.opacity(0.2))
                .overlay {
                    Circle()
                        .fill(Color.chopGolden)
                        .frame(width: 8, height: 8)
                        .phaseAnimator([false, true]) { content, isSmall in
                            content.scaleEffect(isSmall ? 0.6 : 1)
                        } animation: { _ in
                            .easeInOut(duration: 0.7)
                        }
                }
        case .upcoming:
            Circle()
                .strokeBorder(.white.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
        }
    }
}

#Preview {
    ZStack {
        OnboardingBackground(style: .ember)
        PaymentApprovalView(
            session: .sample(),
            item: .pepperBeanStew,
            service: DemoPaymentService(),
            onBack: {},
            onPayAnotherWay: {},
            onApproved: {}
        )
    }
    .preferredColorScheme(.dark)
}
