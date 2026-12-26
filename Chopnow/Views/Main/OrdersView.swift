//
//  OrdersView.swift
//  Chopnow
//

import SwiftUI

/// N8 · Orders. Live orders under Active, receipts under Past, and an invitation to
/// ask Spice when there is nothing to show.
struct OrdersView: View {
    let session: AppSession
    /// Opens another part of the app.
    let open: (MainRoute) -> Void

    private enum Filter: Hashable {
        case active
        case past
    }

    @State private var filter: Filter = .active
    @Namespace private var namespace

    private var orders: [Order] {
        filter == .active ? session.orders.filter(\.isActive) : session.pastOrders
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Orders")
                .font(.jakarta(.bold, size: 32, relativeTo: .largeTitle))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)

            filterControl
                .padding(.top, 12)

            if orders.isEmpty {
                emptyState
                    .transition(.opacity)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(orders) { order in
                            OrderRow(order: order) {
                                open(order.isActive ? .tracking(order.id) : .receipt(order.id))
                            }
                        }
                    }
                    .padding(.top, 18)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.smooth(duration: 0.3), value: filter)
        .animation(.smooth(duration: 0.3), value: orders.map(\.id))
        .sensoryFeedback(.selection, trigger: filter)
    }

    // MARK: - Filter

    private var filterControl: some View {
        HStack(spacing: 0) {
            filterButton(.active, title: "Active")
            filterButton(.past, title: "Past")
        }
        .padding(3)
        .background(.white.opacity(0.07), in: Capsule())
    }

    private func filterButton(_ value: Filter, title: LocalizedStringResource) -> some View {
        let isSelected = filter == value

        return Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                filter = value
            }
        } label: {
            Text(title)
                .font(.jakarta(isSelected ? .semibold : .regular, size: 14, relativeTo: .subheadline))
                .foregroundStyle(isSelected ? Color.chopTextPrimary : Color.chopTextSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background {
                    if isSelected {
                        // One pill slides between the two halves.
                        Capsule()
                            .fill(.white.opacity(0.16))
                            .matchedGeometryEffect(id: "filter", in: namespace)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)

            Image(systemName: "doc.text")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(Color.chopTextPrimary.opacity(0.85))
                .frame(width: 96, height: 96)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(.white.opacity(0.12), lineWidth: 1)
                }
                .accessibilityHidden(true)

            Text(filter == .active ? (session.orders.isEmpty ? "No orders yet" : "Nothing on the way") : "No past orders yet")
                .font(.jakarta(.bold, size: 22, relativeTo: .title2))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.top, 22)

            Text("Your live orders and receipts will show up here.")
                .font(.jakarta(.regular, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 8)

            SpiceNote(text: String(localized: "Hungry? Tell me what you feel like and I’ll find a kitchen near \(session.areaName)."))
                .padding(.top, 28)

            AskSpiceButton {
                open(.chat(nil))
            }
            .padding(.top, 24)

            Spacer(minLength: 20)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The mandarin "Ask Spice" pill on empty screens.
struct AskSpiceButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Ask Spice")
                .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                .foregroundStyle(.white)
                .frame(width: 180, height: 50)
                .background(LinearGradient.chopBrand, in: Capsule())
                .shadow(color: .chopMandarinDeep.opacity(0.45), radius: 16, y: 8)
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.96))
    }
}

/// One order in the list. Live orders show their stage and open the map; past ones open
/// their receipt.
private struct OrderRow: View {
    let order: Order
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    DishPhoto(imageName: order.item.imageName)
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: order.item.name)
                            .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                            .foregroundStyle(Color.chopTextPrimary)
                            .lineLimit(1)

                        Text(verbatim: detail)
                            .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                            .foregroundStyle(Color.chopTextSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        if let rating = order.rating {
                            Text(verbatim: String(repeating: "★", count: rating) + String(repeating: "☆", count: 5 - rating))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.chopGolden)
                                .accessibilityLabel(Text("Rated \(rating) out of 5"))
                        }
                    }

                    Spacer(minLength: 0)

                    Text(order.isActive ? "Track" : "Receipt")
                        .font(.jakarta(.semibold, size: 14, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopMandarinLight)
                }

                if order.isActive {
                    OrderStatusBar(status: order.status)
                }
            }
            .padding(12)
            .chopCard(cornerRadius: 20)
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.98))
    }

    private var detail: String {
        if order.isActive {
            "#\(order.id) · \(String(localized: order.status.title)) · \(order.total.ugx)"
        } else {
            "#\(order.id) · \((order.deliveredAt ?? order.placedAt).formatted(.dateTime.day().month(.abbreviated))) · \(order.total.ugx)"
        }
    }
}

/// The Saved tab: dishes the person has kept with the heart.
struct SavedView: View {
    let session: AppSession
    /// Opens another part of the app.
    let open: (MainRoute) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Saved")
                .font(.jakarta(.bold, size: 32, relativeTo: .largeTitle))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)

            if session.savedItems.isEmpty {
                emptyState
                    .transition(.opacity)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(session.savedItems) { item in
                            DishRow(session: session, item: item) {
                                open(.order(item, skipConfirm: false))
                            }
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                        }

                        LinkButton(title: "Browse the menu") {
                            open(.menu)
                        }
                        .padding(.top, 8)
                    }
                    .padding(.top, 18)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.smooth(duration: 0.3), value: session.savedItemIDs)
    }

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)

            Image(systemName: "heart")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(Color.chopTextPrimary.opacity(0.85))
                .frame(width: 96, height: 96)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(.white.opacity(0.12), lineWidth: 1)
                }
                .accessibilityHidden(true)

            Text("Nothing saved yet")
                .font(.jakarta(.bold, size: 22, relativeTo: .title2))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.top, 22)

            Text("Tap the heart on a dish and it will show up here.")
                .font(.jakarta(.regular, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 8)

            Button {
                open(.menu)
            } label: {
                Text("Browse the menu")
                    .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .frame(width: 200, height: 50)
                    .background(LinearGradient.chopBrand, in: Capsule())
                    .shadow(color: .chopMandarinDeep.opacity(0.45), radius: 16, y: 8)
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.96))
            .padding(.top, 24)

            LinkButton(title: "Ask Spice") {
                open(.chat(nil))
            }
            .padding(.top, 18)

            Spacer(minLength: 20)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The whole menu, with quick filters. Opened from "See all".
struct MenuListView: View {
    let session: AppSession
    /// Opens another part of the app.
    let open: (MainRoute) -> Void

    private enum Filter: String, CaseIterable, Identifiable {
        case all
        case spicy
        case under10k
        case quick
        case noMeat

        var id: String { rawValue }

        var title: LocalizedStringResource {
            switch self {
            case .all: "All"
            case .spicy: "Spicy"
            case .under10k: "Under 10k"
            case .quick: "20 min or less"
            case .noMeat: "No meat"
            }
        }

        func includes(_ item: MenuItem) -> Bool {
            switch self {
            case .all: true
            case .spicy: item.tags.contains(.spicy)
            case .under10k: item.price < 10_000
            case .quick: item.minutes <= 20
            case .noMeat: item.tags.contains(.vegetarian)
            }
        }
    }

    @State private var filter: Filter = .all

    private var items: [MenuItem] {
        MenuItem.menu.filter(filter.includes)
    }

    var body: some View {
        ChopSheet(title: "Menu near you") {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(Filter.allCases) { option in
                                ChoiceChip(title: option.title, isSelected: option == filter) {
                                    withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                                        filter = option
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .scrollIndicators(.hidden)
                    .padding(.horizontal, -16)

                    ForEach(items) { item in
                        DishRow(session: session, item: item) {
                            open(.order(item, skipConfirm: false))
                        }
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                    }

                    if items.isEmpty {
                        Text("Nothing on the menu fits that right now.")
                            .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                            .foregroundStyle(Color.chopTextSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .sensoryFeedback(.selection, trigger: filter)
        }
    }
}

#Preview {
    ZStack {
        OnboardingBackground(style: .ember)
        OrdersView(session: .sample(withPastOrder: true), open: { _ in })
    }
    .preferredColorScheme(.dark)
}

#Preview("Menu") {
    MenuListView(session: .sample(), open: { _ in })
}
