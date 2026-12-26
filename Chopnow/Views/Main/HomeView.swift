//
//  HomeView.swift
//  Chopnow
//

import SwiftUI

/// N1 and R1 · Home. A new person sees Spice's first picks; once they have had an order
/// delivered, their usual moves to the top.
struct HomeView: View {
    let session: AppSession
    /// Opens another part of the app.
    let open: (MainRoute) -> Void
    /// Starts ordering by voice.
    let onVoice: () -> Void

    @State private var hasAppeared = false
    /// The "Tap Spice to order by voice" tip, shown to new people until they act on it.
    @AppStorage("chopnow.showsVoiceTip") private var showsVoiceTip = true

    private var isReturning: Bool {
        session.usualOrder != nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .staggeredEntrance(isVisible: hasAppeared, index: 0)

                askBar
                    .padding(.top, 18)
                    .staggeredEntrance(isVisible: hasAppeared, index: 1)

                ForEach(session.activeOrders) { order in
                    ActiveOrderBanner(order: order) {
                        open(.tracking(order.id))
                    }
                    .padding(.top, 16)
                    .transition(.scale(scale: 0.95).combined(with: .opacity))
                }

                if let usual = session.usualOrder {
                    UsualCard(order: usual) {
                        open(.order(usual.item, skipConfirm: false))
                    }
                    .padding(.top, 20)
                    .staggeredEntrance(isVisible: hasAppeared, index: 2)

                    sectionTitle("Spice thinks you’ll like")
                        .padding(.top, 26)
                        .staggeredEntrance(isVisible: hasAppeared, index: 3)

                    smallCards(MenuItem.moreIdeas, showsNote: true)
                        .padding(.top, 12)
                        .staggeredEntrance(isVisible: hasAppeared, index: 4)

                    RateRow(order: usual) {
                        open(.rate(usual.id))
                    }
                    .padding(.top, 14)
                    .staggeredEntrance(isVisible: hasAppeared, index: 5)
                } else {
                    sectionTitle("Spice’s first picks for you")
                        .padding(.top, 24)
                        .staggeredEntrance(isVisible: hasAppeared, index: 2)

                    if let top = MenuItem.firstPicks.first {
                        HeroDishCard(item: top) {
                            open(.order(top, skipConfirm: false))
                        }
                        .overlay(alignment: .topTrailing) {
                            SaveButton(session: session, item: top)
                                .padding(12)
                        }
                        .padding(.top, 12)
                        .staggeredEntrance(isVisible: hasAppeared, index: 3)
                    }

                    smallCards(Array(MenuItem.firstPicks.dropFirst()), showsNote: false)
                        .padding(.top, 14)
                        .staggeredEntrance(isVisible: hasAppeared, index: 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .animation(.spring(duration: 0.5, bounce: 0.2), value: session.activeOrders.map(\.id))
        }
        .scrollIndicators(.hidden)
        .overlay(alignment: .bottom) {
            if showsVoiceTip && !isReturning && session.orders.isEmpty {
                VoiceTip()
                    .padding(.bottom, 14)
                    .transition(.scale(scale: 0.8, anchor: .bottom).combined(with: .opacity))
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.2)) {
                            showsVoiceTip = false
                        }
                    }
            }
        }
        .onAppear {
            hasAppeared = true
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: greeting)
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)

                // The delivery address; tap to change it.
                Button {
                    open(.addresses)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.chopMandarinLight)

                        Text(verbatim: session.placeName)
                            .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                            .foregroundStyle(Color.chopTextPrimary)
                            .lineLimit(1)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.chopTextSecondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScaleButtonStyle(pressedScale: 0.97))
                .accessibilityLabel(Text("Delivering to \(session.placeName)"))
                .accessibilityHint("Changes the delivery address")
            }

            Spacer(minLength: 12)

            GlassIconButton(systemImage: "bell", accessibilityLabel: "Notifications") {
                open(.notifications)
            }
            .overlay(alignment: .topTrailing) {
                if session.hasUnreadActivity {
                    Circle()
                        .fill(Color.chopMandarinLight)
                        .frame(width: 10, height: 10)
                        .overlay {
                            Circle().strokeBorder(Color.chopCanvas, lineWidth: 2)
                        }
                        .offset(x: -1, y: 1)
                        .transition(.scale)
                        .accessibilityHidden(true)
                }
            }
            .animation(.spring(duration: 0.3, bounce: 0.4), value: session.hasUnreadActivity)
        }
    }

    /// "Good afternoon, Amina", or "Welcome back, Amina" for people who have ordered before.
    private var greeting: String {
        if isReturning {
            return String(localized: "Welcome back, \(session.firstName)")
        }
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return String(localized: "Good morning, \(session.firstName)")
        case 12..<17: return String(localized: "Good afternoon, \(session.firstName)")
        default: return String(localized: "Good evening, \(session.firstName)")
        }
    }

    // MARK: - Ask Spice

    /// Tapping the bar opens typed chat with Spice; the microphone starts voice ordering.
    private var askBar: some View {
        HStack(spacing: 8) {
            Button {
                open(.chat(nil))
            } label: {
                HStack(spacing: 12) {
                    SpiceBadge(size: 30)

                    Text(isReturning ? "“Order my usual” or ask anything…" : "Ask Spice for anything…")
                        .font(.jakarta(.regular, size: 16, relativeTo: .body))
                        .foregroundStyle(Color.chopTextSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.leading, 12)
                .frame(height: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.98))
            .accessibilityLabel("Ask Spice")
            .accessibilityHint("Opens chat so you can type what you want")

            Button {
                showsVoiceTip = false
                onVoice()
            } label: {
                Image(systemName: "mic.fill")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(LinearGradient.chopBrand, in: Circle())
                    .contentShape(Circle().inset(by: -8))
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.9))
            .accessibilityLabel("Order by voice")
        }
        .padding(.trailing, 8)
        .background(.white.opacity(0.06), in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(Color.chopMandarin.opacity(0.45), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Sections

    private func sectionTitle(_ title: LocalizedStringResource) -> some View {
        HStack {
            Text(title)
                .font(.jakarta(.semibold, size: 18, relativeTo: .title3))
                .foregroundStyle(Color.chopTextPrimary)

            Spacer()

            LinkButton(title: "See all") {
                open(.menu)
            }
        }
    }

    private func smallCards(_ items: [MenuItem], showsNote: Bool) -> some View {
        HStack(spacing: 12) {
            ForEach(items) { item in
                SmallDishCard(item: item, showsNote: showsNote) {
                    open(.order(item, skipConfirm: false))
                }
                .overlay(alignment: .topTrailing) {
                    SaveButton(session: session, item: item, size: 30)
                        .padding(8)
                }
            }
        }
    }
}

// MARK: - Cards

/// The large top pick: a full-width photo with the dish's details over it.
private struct HeroDishCard: View {
    let item: MenuItem
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            DishPhoto(imageName: item.wideImageName ?? item.imageName)
                .frame(height: 228)
                .overlay {
                    // Darken the bottom so the text reads over the photo.
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.35),
                            .init(color: .black.opacity(0.85), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .overlay(alignment: .topLeading) {
                    MatchBadge(percent: item.matchPercent)
                        .padding(14)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: item.name)
                            .font(.jakarta(.bold, size: 22, relativeTo: .title2))
                            .foregroundStyle(.white)

                        Text(verbatim: "\(item.kitchen) · \(item.minutes) min · \(item.price.ugx)")
                            .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                            .foregroundStyle(.white.opacity(0.8))

                        if let reason = item.reason {
                            HStack(spacing: 6) {
                                SpiceBadge(size: 14)
                                Text(verbatim: reason)
                                    .font(.jakarta(.medium, size: 13, relativeTo: .footnote))
                                    .foregroundStyle(.white)
                            }
                            .padding(.top, 2)
                        }
                    }
                    .padding(16)
                }
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(.white.opacity(0.12), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.98))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(item.name), \(item.kitchen), \(item.minutes) minutes, \(item.price.ugx), \(item.matchPercent)% match"))
        .accessibilityHint("Opens the order")
    }
}

/// A half-width dish card: photo on top, name and price below.
private struct SmallDishCard: View {
    let item: MenuItem
    /// Show a few words about the dish instead of its price and time.
    let showsNote: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                DishPhoto(imageName: item.imageName)
                    .frame(height: 104)
                    .overlay(alignment: .topLeading) {
                        MatchBadge(percent: item.matchPercent)
                            .padding(8)
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: item.name)
                        .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                        .foregroundStyle(Color.chopTextPrimary)
                        .lineLimit(1)

                    Text(verbatim: showsNote ? (item.note ?? "") : "\(item.price.ugx) · \(item.minutes) min")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(hex: 0x1A1412).opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(.white.opacity(0.1), lineWidth: 1)
            }
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.97))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(item.name), \(item.price.ugx), \(item.minutes) minutes, \(item.matchPercent)% match"))
    }
}

/// "Your usual": the last delivered order, ready to reorder in one tap.
private struct UsualCard: View {
    let order: Order
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your usual")
                        .font(.jakarta(.semibold, size: 12, relativeTo: .caption))
                        .textCase(.uppercase)
                        .kerning(0.8)
                        .foregroundStyle(.white.opacity(0.85))

                    Text(verbatim: order.title)
                        .font(.jakarta(.bold, size: 20, relativeTo: .title3))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(verbatim: "\(order.item.kitchen) · last ordered \(lastOrdered)")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(.white.opacity(0.8))
                }

                Spacer(minLength: 0)

                DishPhoto(imageName: order.item.imageName)
                    .frame(width: 84, height: 84)
                    .clipShape(Circle())
                    .overlay {
                        Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1.5)
                    }
                    .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                    .accessibilityHidden(true)
            }

            Button(action: action) {
                Text(verbatim: String(localized: "Reorder · \(order.total.ugx)"))
                    .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopInk)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.97))
        }
        .padding(18)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.chopMandarinLight, Color.chopMandarinDeep.opacity(0.75), Color(hex: 0x4A2416)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(.white.opacity(0.2), lineWidth: 1)
        }
        .shadow(color: .chopMandarinDeep.opacity(0.3), radius: 18, y: 10)
    }

    /// "today", "yesterday" or the weekday, e.g. "Tuesday".
    private var lastOrdered: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(order.placedAt) {
            return String(localized: "today")
        }
        if calendar.isDateInYesterday(order.placedAt) {
            return String(localized: "yesterday")
        }
        return order.placedAt.formatted(.dateTime.weekday(.wide))
    }
}

/// A nudge to rate the last delivered order.
private struct RateRow: View {
    let order: Order
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            content
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.98))
    }

    private var content: some View {
        HStack(spacing: 12) {
            DishPhoto(imageName: order.item.imageName)
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: order.item.name)
                    .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextPrimary)
                    .lineLimit(1)

                Text("Delivered \(deliveredDay)")
                    .font(.jakarta(.regular, size: 12, relativeTo: .caption))
                    .foregroundStyle(Color.chopTextSecondary)

                if let rating = order.rating {
                    Text(verbatim: String(repeating: "★", count: rating) + String(repeating: "☆", count: 5 - rating))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.chopGolden)
                        .accessibilityLabel(Text("You rated it \(rating) out of 5"))
                } else {
                    Text("Rate it to sharpen Spice’s picks")
                        .font(.jakarta(.semibold, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopMandarinLight)
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.chopTextSecondary)
                .accessibilityHidden(true)
        }
        .padding(12)
        .chopCard(cornerRadius: 18)
        .accessibilityElement(children: .combine)
    }

    private var deliveredDay: String {
        let date = order.deliveredAt ?? order.placedAt
        if Calendar.current.isDateInToday(date) {
            return String(localized: "today")
        }
        return date.formatted(.dateTime.weekday(.abbreviated))
    }
}

/// Shown while an order is live: what stage it is at, with a shortcut to the map.
private struct ActiveOrderBanner: View {
    let order: Order
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: order.status.systemImage)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(LinearGradient.chopBrand, in: Circle())
                        .contentTransition(.symbolEffect(.replace))
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: headline)
                            .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                            .foregroundStyle(Color.chopTextPrimary)
                            .lineLimit(1)
                            .contentTransition(.opacity)

                        Text(verbatim: "\(order.item.name) · \(String(localized: "arrives about \(order.expectedAt.shortClock)"))")
                            .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                            .foregroundStyle(Color.chopTextSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }

                    Spacer(minLength: 0)

                    Text("Track")
                        .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopMandarinLight)
                }

                OrderStatusBar(status: order.status)
            }
            .padding(14)
            .chopCard(cornerRadius: 20)
            .animation(.smooth(duration: 0.35), value: order.status)
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.98))
    }

    private var headline: String {
        switch order.status {
        case .confirmed: String(localized: "Order confirmed")
        case .cooking: String(localized: "\(order.item.kitchen) is cooking")
        case .onTheWay: String(localized: "\(order.riderName) is on the way · \(order.minutesLeft) min")
        case .arriving: String(localized: "\(order.riderName) is arriving")
        case .delivered: String(localized: "Delivered")
        }
    }
}

/// The white speech bubble pointing at the Spice button.
private struct VoiceTip: View {
    var body: some View {
        Text("Tap Spice to order by voice")
            .font(.jakarta(.medium, size: 14, relativeTo: .subheadline))
            .foregroundStyle(Color.chopInk)
            .padding(.horizontal, 16)
            .frame(height: 38)
            .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(alignment: .bottom) {
                // The little pointer under the bubble.
                Rectangle()
                    .fill(.white)
                    .frame(width: 12, height: 12)
                    .rotationEffect(.degrees(45))
                    .offset(y: 5)
            }
            .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
            // A gentle bob draws the eye without nagging.
            .phaseAnimator([false, true]) { content, isUp in
                content.offset(y: isUp ? -4 : 0)
            } animation: { _ in
                .easeInOut(duration: 1.1)
            }
    }
}

#Preview("New") {
    ZStack {
        OnboardingBackground(style: .ember)
        HomeView(session: .sample(), open: { _ in }, onVoice: {})
    }
    .preferredColorScheme(.dark)
}

#Preview("Returning") {
    ZStack {
        OnboardingBackground(style: .ember)
        HomeView(session: .sample(withPastOrder: true), open: { _ in }, onVoice: {})
    }
    .preferredColorScheme(.dark)
}
