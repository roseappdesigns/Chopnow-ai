//
//  OrdersView.swift
//  Chopnow
//

import SwiftUI

/// N8 · Orders. Live orders under Active, receipts under Past, and an invitation to
/// ask Spice when there is nothing to show.
struct OrdersView: View {
    let session: AppSession
    let onAskSpice: () -> Void
    let onTrack: (Order.ID) -> Void
    let onHelp: (Order.ID) -> Void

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
                                order.isActive ? onTrack(order.id) : onHelp(order.id)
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

            Button(action: onAskSpice) {
                Text("Ask Spice")
                    .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .frame(width: 180, height: 50)
                    .background(LinearGradient.chopBrand, in: Capsule())
                    .shadow(color: .chopMandarinDeep.opacity(0.45), radius: 16, y: 8)
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.96))
            .padding(.top, 24)

            Spacer(minLength: 20)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

/// One order in the list. Live orders open tracking; past ones open help.
private struct OrderRow: View {
    let order: Order
    let action: () -> Void

    var body: some View {
        Button(action: action) {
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
                }

                Spacer(minLength: 0)

                Text(order.isActive ? "Track" : "Get help")
                    .font(.jakarta(.semibold, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopMandarinLight)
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
            "#\(order.id) · \(String(localized: "Delivered \((order.deliveredAt ?? order.placedAt).shortClock)")) · \(order.total.ugx)"
        }
    }
}

/// The Saved tab. There is no design for it yet, so it shows an empty state in the house style.
struct SavedView: View {
    let onAskSpice: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Saved")
                .font(.jakarta(.bold, size: 32, relativeTo: .largeTitle))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)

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

                Text("Dishes and kitchens you save will show up here.")
                    .font(.jakarta(.regular, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.top, 8)

                Button(action: onAskSpice) {
                    Text("Ask Spice")
                        .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                        .foregroundStyle(.white)
                        .frame(width: 180, height: 50)
                        .background(LinearGradient.chopBrand, in: Capsule())
                        .shadow(color: .chopMandarinDeep.opacity(0.45), radius: 16, y: 8)
                }
                .buttonStyle(PressScaleButtonStyle(pressedScale: 0.96))
                .padding(.top, 24)

                Spacer(minLength: 20)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

#Preview {
    ZStack {
        OnboardingBackground(style: .ember)
        OrdersView(session: .sample(), onAskSpice: {}, onTrack: { _ in }, onHelp: { _ in })
    }
    .preferredColorScheme(.dark)
}
