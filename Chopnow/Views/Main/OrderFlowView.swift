//
//  OrderFlowView.swift
//  Chopnow
//

import SwiftUI

/// Ordering one dish from start to finish: confirm, approve the payment, order placed,
/// then live tracking.
struct OrderFlowView: View {
    let session: AppSession
    let item: MenuItem
    /// Start at the payment step, for orders already confirmed by voice.
    var skipConfirm = false
    var paymentService: any PaymentServicing = DemoPaymentService()
    let onClose: () -> Void

    private enum Stage: Hashable {
        case confirm
        case payment
        case placed(Order.ID)
        case tracking(Order.ID)
    }

    @State private var stage: Stage?

    var body: some View {
        ZStack {
            OnboardingBackground(style: .ember)

            Group {
                switch stage ?? (skipConfirm ? .payment : .confirm) {
                case .confirm:
                    ConfirmOrderView(session: session, item: item, onClose: onClose) {
                        show(.payment)
                    }
                case .payment:
                    PaymentApprovalView(
                        session: session,
                        item: item,
                        service: paymentService,
                        onBack: { skipConfirm ? onClose() : show(.confirm) },
                        onPayAnotherWay: { show(.confirm) }
                    ) {
                        let order = session.placeOrder(for: item)
                        show(.placed(order.id))
                    }
                case .placed(let id):
                    OrderPlacedView(session: session, orderID: id) {
                        show(.tracking(id))
                    }
                case .tracking(let id):
                    LiveTrackingView(session: session, orderID: id, onClose: onClose)
                }
            }
            .transition(.opacity)
        }
        .preferredColorScheme(.dark)
    }

    private func show(_ newStage: Stage) {
        withAnimation(.smooth(duration: 0.45)) {
            stage = newStage
        }
    }
}

// MARK: - N2 · Confirm order

/// The dish, where it is going, how it is paid for and what it costs, under a big photo.
private struct ConfirmOrderView: View {
    let session: AppSession
    let item: MenuItem
    let onClose: () -> Void
    let onPay: () -> Void

    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 150)

            panel
                .offset(y: hasAppeared ? 0 : 500)
                .animation(.spring(duration: 0.6, bounce: 0.15), value: hasAppeared)
        }
        .background(alignment: .top) {
            DishPhoto(imageName: item.wideImageName ?? item.imageName)
                .frame(height: 380)
                .overlay(Color.black.opacity(0.25))
                .ignoresSafeArea(edges: .top)
                .scaleEffect(hasAppeared ? 1 : 1.12, anchor: .top)
                .animation(.easeOut(duration: 0.9), value: hasAppeared)
                .accessibilityHidden(true)
        }
        .onAppear {
            hasAppeared = true
        }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(.white.opacity(0.3))
                .frame(width: 36, height: 5)
                .padding(.top, 10)
                .accessibilityHidden(true)

            HStack {
                Text("Confirm order")
                    .font(.jakarta(.bold, size: 22, relativeTo: .title2))
                    .foregroundStyle(Color.chopTextPrimary)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                GlassIconButton(systemImage: "xmark", accessibilityLabel: "Close", action: onClose)
            }
            .padding(.top, 12)

            // The dish.
            HStack(spacing: 12) {
                DishPhoto(imageName: item.imageName)
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: item.name)
                        .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                        .foregroundStyle(Color.chopTextPrimary)

                    Text(verbatim: [item.extra.map { "+ \($0)" }, item.kitchen].compactMap { $0 }.joined(separator: " · "))
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 8)

                Text(verbatim: item.price.ugx)
                    .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextPrimary)
                    .fixedSize()
            }
            .padding(.top, 14)
            .accessibilityElement(children: .combine)

            divider
                .padding(.top, 16)

            // Where it is going.
            HStack(spacing: 12) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.chopMandarinLight)
                    .frame(width: 24)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: session.placeName)
                        .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopTextPrimary)
                        .lineLimit(1)

                    Text("Arrives about \(Date.now.addingTimeInterval(Double(item.minutes) * 60).shortClock)")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)
                }

                Spacer(minLength: 8)

                // TODO: Change the address once the address screens are designed.
                LinkButton(title: "Change") {}
            }
            .padding(.top, 14)

            // How it is paid for.
            HStack(spacing: 12) {
                WalletTile(carrier: session.carrier)

                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: session.walletLabel)
                        .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopTextPrimary)

                    Text("Pay with")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)
                }

                Spacer(minLength: 8)

                // TODO: Change the payment method once the payment screens are designed.
                LinkButton(title: "Change") {}
            }
            .padding(12)
            .chopCard(cornerRadius: 18)
            .padding(.top, 14)

            // What it costs.
            VStack(spacing: 8) {
                costRow("Food", amount: item.price)
                costRow("Delivery", amount: MenuItem.deliveryFee)
                divider
                costRow("Total", amount: item.total, isTotal: true)
            }
            .padding(.top, 14)

            SpiceNote(text: String(localized: "You’ll get an \(session.carrier.walletName) prompt on this phone. Your PIN stays with your network."))
                .padding(.top, 14)

            PrimaryButton(title: "Pay \(item.total.ugx)", action: onPay)
                .padding(.top, 14)
                .padding(.bottom, 7)
        }
        .padding(.horizontal, 16)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color(hex: 0x1A1210))
                .overlay {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .fill(LinearGradient(colors: [.clear, Color.chopMandarinDeep.opacity(0.14)], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                .overlay {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .strokeBorder(.white.opacity(0.1), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.5), radius: 24, y: -6)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(.white.opacity(0.1))
            .frame(height: 1)
    }

    private func costRow(_ title: LocalizedStringResource, amount: Int, isTotal: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(.jakarta(isTotal ? .semibold : .regular, size: 15, relativeTo: .subheadline))
                .foregroundStyle(isTotal ? Color.chopTextPrimary : Color.chopTextSecondary)

            Spacer()

            Text(verbatim: amount.ugx)
                .font(.jakarta(isTotal ? .bold : .medium, size: isTotal ? 17 : 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - N4 · Order placed

/// "Order placed!" with the receipt and an invitation to turn on rider alerts.
private struct OrderPlacedView: View {
    let session: AppSession
    let orderID: Order.ID
    let onContinue: () -> Void

    @State private var orbState: SpiceOrbState = .thinking
    @State private var hasAppeared = false
    @State private var isAsking = false
    /// False once the person has already answered the iOS alerts question.
    @State private var canAskForAlerts = true

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            SpiceOrbView(state: orbState)
                .frame(width: 230, height: 230)

            Text("Order placed!")
                .font(.jakarta(.bold, size: 28, relativeTo: .title))
                .foregroundStyle(Color.chopTextPrimary)
                .staggeredEntrance(isVisible: hasAppeared, index: 3)

            if let order = session.order(withID: orderID) {
                Text("\(order.item.kitchen) is cooking. Arrives about \(order.expectedAt.shortClock).")
                    .font(.jakarta(.regular, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 8)
                    .staggeredEntrance(isVisible: hasAppeared, index: 4)

                receiptCard(order)
                    .padding(.top, 26)
                    .staggeredEntrance(isVisible: hasAppeared, index: 6)

                if canAskForAlerts {
                    alertsCard(order)
                        .padding(.top, 14)
                        .staggeredEntrance(isVisible: hasAppeared, index: 8)
                }
            }

            Spacer(minLength: 16)
            Spacer(minLength: 0)

            if canAskForAlerts {
                Button("Not now", action: onContinue)
                    .font(.jakarta(.medium, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextSecondary)
                    .padding(.bottom, 16)
                    .staggeredEntrance(isVisible: hasAppeared, index: 10)

                PrimaryButton(title: "Turn on alerts") {
                    guard !isAsking else { return }
                    isAsking = true
                    Task {
                        // iOS shows its own permission alert here (N5).
                        await OrderAlerts.requestPermission()
                        onContinue()
                    }
                }
                .padding(.bottom, 7)
                .staggeredEntrance(isVisible: hasAppeared, index: 10)
            } else {
                PrimaryButton(title: "Track order", action: onContinue)
                    .padding(.bottom, 7)
                    .staggeredEntrance(isVisible: hasAppeared, index: 10)
            }
        }
        .padding(.horizontal, 16)
        .onAppear {
            hasAppeared = true
        }
        .task {
            canAskForAlerts = await OrderAlerts.canAsk()
            try? await Task.sleep(for: .seconds(0.6))
            orbState = .done
        }
        .sensoryFeedback(.success, trigger: orbState == .done)
    }

    private func receiptCard(_ order: Order) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                DishPhoto(imageName: order.item.imageName)
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: order.item.name)
                        .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                        .foregroundStyle(Color.chopTextPrimary)

                    Text(verbatim: "\(String(localized: "Order #\(String(order.id))")) · \(order.item.kitchen)")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                SuccessChip(text: "Paid")
            }

            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)
                .padding(.vertical, 14)

            HStack {
                Text(verbatim: "\(order.total.ugx) · \(session.shortWalletLabel)")
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer()

                Label("Receipt in Orders", systemImage: "checkmark")
                    .labelStyle(.titleAndIcon)
                    .font(.jakarta(.semibold, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopSuccess)
            }
        }
        .padding(16)
        .chopCard()
        .accessibilityElement(children: .combine)
    }

    private func alertsCard(_ order: Order) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "bell")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(LinearGradient.chopBrand, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Know when \(order.riderName) is close")
                    .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Color.chopTextPrimary)

                Text("Turn on alerts for rider updates.")
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
                    .lineSpacing(2)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .chopCard()
        .accessibilityElement(children: .combine)
    }
}

#Preview("Confirm") {
    OrderFlowView(session: .sample(), item: .pepperBeanStew) {}
}

#Preview("Placed") {
    @Previewable @State var session = AppSession.sample()
    @Previewable @State var orderID: Order.ID?

    ZStack {
        OnboardingBackground(style: .ember)
        if let orderID {
            OrderPlacedView(session: session, orderID: orderID) {}
        }
    }
    .preferredColorScheme(.dark)
    .onAppear {
        orderID = session.placeOrder(for: .pepperBeanStew).id
    }
}
