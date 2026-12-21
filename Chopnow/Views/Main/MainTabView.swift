//
//  MainTabView.swift
//  Chopnow
//

import SwiftUI

/// The main app after sign-up: Home, Orders, Spice, Saved and Profile, with ordering,
/// tracking and help shown over the top.
struct MainTabView: View {
    let session: AppSession
    /// Called when the person signs out.
    var onSignOut: () -> Void = {}

    /// A full-screen flow shown over the tabs.
    private enum Cover: Identifiable {
        case order(MenuItem, skipConfirm: Bool)
        case tracking(Order.ID)
        case help(Order.ID?)

        var id: String {
            switch self {
            case .order(let item, _): "order-\(item.id)"
            case .tracking(let id): "tracking-\(id)"
            case .help(let id): "help-\(id.map(String.init) ?? "general")"
            }
        }
    }

    @State private var tab: MainTab = .home
    @State private var cover: Cover?
    /// How many orders there were when ordering by voice began, to tell if one was placed.
    @State private var orderCountBeforeVoice = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            OnboardingBackground(style: .ember)

            Group {
                switch tab {
                case .home:
                    HomeView(
                        session: session,
                        onOrder: { cover = .order($0, skipConfirm: false) },
                        onAskSpice: { select(.spice) },
                        onTrack: { cover = .tracking($0) }
                    )
                case .orders:
                    OrdersView(
                        session: session,
                        onAskSpice: { select(.spice) },
                        onTrack: { cover = .tracking($0) },
                        onHelp: { cover = .help($0) }
                    )
                case .spice:
                    SpiceVoiceView(
                        session: session,
                        onClose: { select(.home) },
                        onConfirm: {
                            orderCountBeforeVoice = session.orders.count
                            cover = .order($0, skipConfirm: true)
                        },
                        onChange: {
                            orderCountBeforeVoice = session.orders.count
                            cover = .order($0, skipConfirm: false)
                        }
                    )
                case .saved:
                    SavedView(onAskSpice: { select(.spice) })
                case .profile:
                    ProfileView(
                        session: session,
                        onHelp: { cover = .help(session.orders.first?.id) },
                        onSignOut: onSignOut
                    )
                }
            }
            .transition(.opacity)
            // Leave room for the floating tab bar.
            .safeAreaPadding(.bottom, 92)

            MainTabBar(selection: $tab)
                .padding(.bottom, 4)
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(item: $cover) { cover in
            switch cover {
            case .order(let item, let skipConfirm):
                OrderFlowView(session: session, item: item, skipConfirm: skipConfirm) {
                    self.cover = nil
                    // A finished voice order lands on Home, not back on the question.
                    if tab == .spice, session.orders.count > orderCountBeforeVoice {
                        tab = .home
                    }
                }
            case .tracking(let id):
                LiveTrackingView(session: session, orderID: id, onClose: { self.cover = nil }) {
                    // Swap tracking for help once this cover has gone.
                    self.cover = nil
                    Task {
                        try? await Task.sleep(for: .seconds(0.5))
                        self.cover = .help(id)
                    }
                }
            case .help(let id):
                OrderHelpView(session: session, orderID: id) {
                    self.cover = nil
                }
            }
        }
    }

    private func select(_ newTab: MainTab) {
        withAnimation(.spring(duration: 0.4, bounce: 0.25)) {
            tab = newTab
        }
    }
}

#Preview("New") {
    MainTabView(session: .sample())
}

#Preview("Returning") {
    MainTabView(session: .sample(withPastOrder: true))
}
