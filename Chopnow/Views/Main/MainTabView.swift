//
//  MainTabView.swift
//  Chopnow
//

import SwiftUI

/// The main app after sign-up: Home, Orders, Spice, Saved and Profile, with ordering,
/// tracking, chat and the smaller screens shown over the top.
struct MainTabView: View {
    let session: AppSession
    /// Called when the person signs out.
    var onSignOut: () -> Void = {}

    @State private var tab: MainTab = .home
    /// The full-screen flow over the tabs, if any.
    @State private var cover: MainRoute?
    /// The sheet over the tabs, if any.
    @State private var sheet: MainRoute?
    /// How many orders there were when ordering by voice began, to tell if one was placed.
    @State private var orderCountBeforeVoice = 0
    /// One conversation with Spice, shared by chat and voice so it carries on where it left off.
    @State private var conversation: SpiceConversation

    init(session: AppSession, onSignOut: @escaping () -> Void = {}) {
        self.session = session
        self.onSignOut = onSignOut
        _conversation = State(initialValue: SpiceConversation(session: session))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            OnboardingBackground(style: .ember)

            Group {
                switch tab {
                case .home:
                    HomeView(session: session, open: open) {
                        select(.spice)
                    }
                case .orders:
                    OrdersView(session: session, open: open)
                case .spice:
                    SpiceVoiceView(
                        session: session,
                        conversation: conversation,
                        onClose: { select(.home) },
                        onType: { open(.chat(nil)) },
                        onOrder: { item, skipConfirm in
                            orderCountBeforeVoice = session.orders.count
                            open(.order(item, skipConfirm: skipConfirm))
                        },
                        open: open
                    )
                case .saved:
                    SavedView(session: session, open: open)
                case .profile:
                    ProfileView(session: session, open: open, onSignOut: onSignOut)
                }
            }
            .transition(.opacity)
            // Leave room for the floating tab bar.
            .safeAreaPadding(.bottom, 92)

            MainTabBar(selection: $tab)
                .padding(.bottom, 4)
        }
        .preferredColorScheme(.dark)
        .onChange(of: tab) {
            if tab == .spice {
                // They have found voice ordering; the tip on Home has done its job.
                UserDefaults.standard.set(false, forKey: "chopnow.showsVoiceTip")
            }
        }
        .orderBanner(session: session) { orderID in
            openOrder(orderID)
        }
        .fullScreenCover(item: $cover) { route in
            coverContent(route)
        }
        .sheet(item: $sheet) { route in
            sheetContent(route)
        }
    }

    // MARK: - Routing

    /// Shows `route`, first putting away whatever is already showing over the tabs.
    private func open(_ route: MainRoute) {
        let isBusy = cover != nil || sheet != nil
        cover = nil
        sheet = nil

        Task {
            if isBusy {
                // Let the old screen leave before the new one arrives.
                try? await Task.sleep(for: .seconds(0.55))
            }
            if route.isFullScreen {
                cover = route
            } else {
                sheet = route
            }
        }
    }

    /// Live orders open on the map; delivered ones open their receipt.
    private func openOrder(_ id: Order.ID) {
        guard let order = session.order(withID: id) else { return }
        open(order.isActive ? .tracking(id) : .receipt(id))
    }

    private func select(_ newTab: MainTab) {
        withAnimation(.spring(duration: 0.4, bounce: 0.25)) {
            tab = newTab
        }
    }

    // MARK: - Destinations

    @ViewBuilder
    private func coverContent(_ route: MainRoute) -> some View {
        switch route {
        case .order(let item, let skipConfirm):
            OrderFlowView(
                session: session,
                item: item,
                skipConfirm: skipConfirm,
                onClose: {
                    cover = nil
                    // A finished voice order lands on Home, not back on the question.
                    if tab == .spice, session.orders.count > orderCountBeforeVoice {
                        tab = .home
                    }
                },
                onHelp: { open(.help($0)) }
            )
        case .tracking(let id):
            LiveTrackingView(session: session, orderID: id, onClose: { cover = nil }) {
                open(.help(id))
            }
        case .help(let id):
            OrderHelpView(session: session, orderID: id) {
                cover = nil
            }
        case .chat(let text):
            SpiceChatView(session: session, conversation: conversation, initialText: text, onClose: { cover = nil }, open: open)
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private func sheetContent(_ route: MainRoute) -> some View {
        switch route {
        case .menu:
            MenuListView(session: session, open: open)
        case .notifications:
            NotificationsView(session: session, onOpenOrder: openOrder)
        case .addresses:
            AddressBookView(session: session)
        case .payment:
            PaymentMethodsView(session: session)
        case .emailUpdates:
            EmailUpdatesView(session: session)
        case .editProfile:
            EditProfileView(session: session)
        case .settings:
            SettingsView(session: session)
        case .rate(let id):
            RateOrderView(session: session, orderID: id)
        case .receipt(let id):
            ReceiptView(session: session, orderID: id, open: open)
        default:
            EmptyView()
        }
    }
}

#Preview("New") {
    MainTabView(session: .sample())
}

#Preview("Returning") {
    MainTabView(session: .sample(withPastOrder: true))
}
