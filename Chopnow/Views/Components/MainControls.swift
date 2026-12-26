//
//  MainControls.swift
//  Chopnow
//

import SwiftUI

// MARK: - Card

extension View {
    /// The dark translucent card used throughout the main app.
    func chopCard(cornerRadius: CGFloat = 22) -> some View {
        self
            .background(Color(hex: 0x1A1412).opacity(0.82), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(0.1), lineWidth: 1)
            }
    }
}

// MARK: - Spice note

/// Something Spice says, in a warm tinted card with its orb.
struct SpiceNote: View {
    let text: String
    var badgeSize: CGFloat = 26

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            SpiceBadge(size: badgeSize)

            Text(verbatim: text)
                .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, 14)
        .padding(.trailing, 16)
        .padding(.vertical, 12)
        .background(Color.chopBrandTint.opacity(0.75), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.chopMandarin.opacity(0.4), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Match badge

/// "94% match" on a dish photo.
struct MatchBadge: View {
    let percent: Int

    var body: some View {
        Text("\(percent)% match")
            .font(.jakarta(.semibold, size: 12, relativeTo: .caption))
            .foregroundStyle(Color.chopGolden)
            .padding(.horizontal, 10)
            .frame(height: 24)
            .background(Color(hex: 0x1C1614).opacity(0.85), in: Capsule())
            .overlay {
                Capsule().strokeBorder(Color.chopGolden.opacity(0.35), lineWidth: 1)
            }
    }
}

// MARK: - Wallet tile

/// The mobile money network's logo tile.
struct WalletTile: View {
    let carrier: MobileCarrier
    var size: CGFloat = 36

    var body: some View {
        Text(verbatim: carrier.badgeText)
            .font(.system(size: size * 0.3, weight: .heavy))
            .foregroundStyle(carrier == .mtn ? Color.black : .white)
            .frame(width: size, height: size)
            .background(
                carrier == .mtn ? Color(hex: 0xFFCC00) : Color(hex: 0xE4002B),
                in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            )
            .accessibilityHidden(true)
    }
}

// MARK: - Buttons

/// A translucent full-width capsule for the less important of two actions.
struct SecondaryButton: View {
    let title: Text
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            title
                .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextPrimary.opacity(isEnabled ? 1 : 0.6))
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
                .background(.white.opacity(0.08), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1)
                }
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.97))
        .disabled(!isEnabled)
    }
}

/// A plain mandarin text button, e.g. "See all".
struct LinkButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopMandarinLight)
                .contentShape(Rectangle().inset(by: -8))
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

// MARK: - Screen title bar

/// Back or close on the left with a centred title, for screens shown over the tabs.
struct ModalTopBar: View {
    var systemImage = "chevron.left"
    var accessibilityLabel: LocalizedStringResource = "Back"
    let title: Text
    let action: () -> Void

    var body: some View {
        ZStack {
            title
                .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                .foregroundStyle(Color.chopTextPrimary)

            HStack {
                GlassIconButton(systemImage: systemImage, accessibilityLabel: accessibilityLabel, action: action)
                Spacer()
            }
        }
    }
}

// MARK: - Payment tile

/// The logo tile for a way to pay: the network's colours, or a banknote for cash.
struct PaymentTile: View {
    let method: PaymentMethod
    var size: CGFloat = 36

    var body: some View {
        if let carrier = method.carrier {
            WalletTile(carrier: carrier, size: size)
        } else {
            Image(systemName: "banknote")
                .font(.system(size: size * 0.42, weight: .medium))
                .foregroundStyle(Color.chopSuccess)
                .frame(width: size, height: size)
                .background(Color.chopSuccess.opacity(0.16), in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Save button

/// The heart that saves a dish, or removes it from Saved.
struct SaveButton: View {
    let session: AppSession
    let item: MenuItem
    var size: CGFloat = 34

    var body: some View {
        let isSaved = session.isSaved(item)

        Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.5)) {
                session.toggleSaved(item)
            }
        } label: {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(isSaved ? Color.chopMandarinLight : .white)
                .symbolEffect(.bounce, value: isSaved)
                .frame(width: size, height: size)
                .background(Color(hex: 0x1C1614).opacity(0.8), in: Circle())
                .overlay {
                    Circle().strokeBorder(.white.opacity(0.18), lineWidth: 1)
                }
                .contentShape(Circle().inset(by: -6))
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.85))
        .sensoryFeedback(.selection, trigger: isSaved)
        .accessibilityLabel(isSaved ? Text("Remove \(item.name) from saved") : Text("Save \(item.name)"))
    }
}

// MARK: - Dish row

/// A dish in a list: photo, name, kitchen and price, with save and order buttons.
struct DishRow: View {
    let session: AppSession
    let item: MenuItem
    let onOrder: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            DishPhoto(imageName: item.imageName)
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: item.name)
                    .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(verbatim: item.kitchen)
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
                    .lineLimit(1)

                Text(verbatim: "\(item.price.ugx) · \(item.minutes) min")
                    .font(.jakarta(.medium, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextPrimary.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            SaveButton(session: session, item: item, size: 32)

            Button(action: onOrder) {
                Text("Order")
                    .font(.jakarta(.semibold, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 13)
                    .frame(height: 34)
                    .background(LinearGradient.chopBrand, in: Capsule())
                    .fixedSize()
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.94))
            .accessibilityLabel(Text("Order \(item.name)"))
        }
        .padding(10)
        .chopCard(cornerRadius: 20)
    }
}

// MARK: - Order status

/// One bar per stage of an order, filled up to the current one.
struct OrderStatusBar: View {
    let status: Order.Status
    /// Show each stage's name under its bar.
    var showsLabels = true

    var body: some View {
        HStack(alignment: .top, spacing: 5) {
            ForEach(Order.Status.allCases, id: \.self) { step in
                VStack(alignment: .leading, spacing: 6) {
                    Capsule()
                        .fill(.white.opacity(0.12))
                        .overlay {
                            Capsule()
                                .fill(LinearGradient.chopBrand)
                                .opacity(step <= status ? 1 : 0)
                        }
                        .frame(height: 4)

                    if showsLabels {
                        Text(step.title)
                            .font(.jakarta(step == status ? .semibold : .regular, size: 10.5, relativeTo: .caption2))
                            .foregroundStyle(step <= status ? Color.chopTextPrimary : Color.chopTextSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .animation(.smooth(duration: 0.4), value: status)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Order status")
        .accessibilityValue(Text(status.title))
    }
}

/// Order news that drops in from the top of the screen and leaves by itself.
private struct OrderBanner: ViewModifier {
    let session: AppSession
    let onOpen: ((Order.ID) -> Void)?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let event = session.banner {
                    Button {
                        session.banner = nil
                        onOpen?(event.orderID)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: event.systemImage)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(LinearGradient.chopBrand, in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: event.title)
                                    .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                                    .foregroundStyle(Color.chopTextPrimary)

                                Text(verbatim: event.detail)
                                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                                    .foregroundStyle(Color.chopTextSecondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }

                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .background(Color(hex: 0x241A16), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.chopMandarin.opacity(0.5), lineWidth: 1)
                        }
                        .shadow(color: .black.opacity(0.5), radius: 20, y: 10)
                    }
                    .buttonStyle(PressScaleButtonStyle(pressedScale: 0.98))
                    .padding(.horizontal, 12)
                    .padding(.top, 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(event.id)
                    // Leave after a few seconds unless newer news has replaced it.
                    .task {
                        try? await Task.sleep(for: .seconds(4.5))
                        if session.banner?.id == event.id {
                            session.banner = nil
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                }
            }
            .animation(.spring(duration: 0.5, bounce: 0.25), value: session.banner?.id)
            .sensoryFeedback(.success, trigger: session.banner?.id)
    }
}

extension View {
    /// Shows order news over this view as it happens. Tapping the banner calls `onOpen`.
    func orderBanner(session: AppSession, onOpen: ((Order.ID) -> Void)? = nil) -> some View {
        modifier(OrderBanner(session: session, onOpen: onOpen))
    }
}

// MARK: - Sheets

/// The frame for a sheet in the main app: a title, a Done button and the dark canvas.
struct ChopSheet<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let content: Content

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .scrollContentBackground(.hidden)
                .background(Color.chopCanvas.ignoresSafeArea())
                .navigationTitle(Text(title))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            dismiss()
                        }
                    }
                }
        }
        .tint(.chopMandarinLight)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Routes

/// Somewhere in the main app a button can lead.
enum MainRoute: Identifiable {
    // Full-screen flows.
    case order(MenuItem, skipConfirm: Bool)
    case tracking(Order.ID)
    case help(Order.ID?)
    /// Typed chat with Spice, optionally starting with something already asked.
    case chat(String?)

    // Sheets.
    case menu
    case notifications
    case addresses
    case payment
    case emailUpdates
    case editProfile
    case settings
    case rate(Order.ID)
    case receipt(Order.ID)

    var isFullScreen: Bool {
        switch self {
        case .order, .tracking, .help, .chat: true
        default: false
        }
    }

    var id: String {
        switch self {
        case .order(let item, let skipConfirm): "order-\(item.id)-\(skipConfirm)"
        case .tracking(let id): "tracking-\(id)"
        case .help(let id): "help-\(id.map(String.init) ?? "general")"
        case .chat(let text): "chat-\(text ?? "")"
        case .menu: "menu"
        case .notifications: "notifications"
        case .addresses: "addresses"
        case .payment: "payment"
        case .emailUpdates: "emailUpdates"
        case .editProfile: "editProfile"
        case .settings: "settings"
        case .rate(let id): "rate-\(id)"
        case .receipt(let id): "receipt-\(id)"
        }
    }
}

// MARK: - Tab bar

enum MainTab: Hashable, CaseIterable {
    case home
    case orders
    case spice
    case saved
    case profile

    var title: LocalizedStringResource {
        switch self {
        case .home: "Home"
        case .orders: "Orders"
        case .spice: "Spice"
        case .saved: "Saved"
        case .profile: "Profile"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .orders: "doc.text"
        case .spice: "sparkle"
        case .saved: "heart"
        case .profile: "person"
        }
    }
}

/// The floating tab bar: four tabs around a raised Spice button.
struct MainTabBar: View {
    @Binding var selection: MainTab

    var body: some View {
        HStack(spacing: 0) {
            tabButton(.home)
            tabButton(.orders)
            spiceLabel
            tabButton(.saved)
            tabButton(.profile)
        }
        .padding(.horizontal, 6)
        .frame(height: 66)
        .background(Color(hex: 0x1E1512).opacity(0.94), in: Capsule())
        .overlay {
            Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
        .overlay(alignment: .top) {
            spiceButton
                .offset(y: -28)
        }
        .padding(.horizontal, 16)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func tabButton(_ tab: MainTab) -> some View {
        let isSelected = selection == tab

        return Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.25)) {
                selection = tab
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.systemImage)
                    .font(.system(size: 18, weight: .medium))
                    .symbolVariant(isSelected ? .fill : .none)
                    .frame(height: 22)

                Text(tab.title)
                    .font(.jakarta(isSelected ? .semibold : .regular, size: 11, relativeTo: .caption2))

                Circle()
                    .fill(Color.chopMandarin)
                    .frame(width: 4, height: 4)
                    .scaleEffect(isSelected ? 1 : 0)
            }
            .foregroundStyle(isSelected ? Color.chopMandarinLight : Color.chopTextSecondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.9))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The word "Spice" under the raised button; the button itself floats above the bar.
    private var spiceLabel: some View {
        Text(MainTab.spice.title)
            .font(.jakarta(selection == .spice ? .semibold : .regular, size: 11, relativeTo: .caption2))
            .foregroundStyle(selection == .spice ? Color.chopMandarinLight : Color.chopTextPrimary)
            .frame(width: 76)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 8)
            .accessibilityHidden(true)
    }

    private var spiceButton: some View {
        Button {
            withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
                selection = .spice
            }
        } label: {
            Circle()
                .fill(LinearGradient.chopBrand)
                .frame(width: 64, height: 64)
                .overlay {
                    // Spice itself, in light sparks on the mandarin disc.
                    SpiceOrbView(state: selection == .spice ? .listening : .idle, palette: .light, sparkCount: 60, sparkScale: 1.6)
                        .frame(width: 96, height: 96)
                        .allowsHitTesting(false)
                }
                .clipShape(Circle())
                .overlay {
                    Circle().strokeBorder(.white.opacity(selection == .spice ? 0.9 : 0.25), lineWidth: selection == .spice ? 2 : 1)
                }
                // A ring in the canvas colour lifts the button off the bar.
                .background {
                    Circle()
                        .fill(Color(hex: 0x1E1512))
                        .padding(-6)
                }
                .shadow(color: .chopMandarin.opacity(0.5), radius: 14, y: 4)
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.92))
        .accessibilityLabel("Spice")
        .accessibilityHint("Order by voice")
        .accessibilityAddTraits(selection == .spice ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var tab = MainTab.home

    ZStack(alignment: .bottom) {
        OnboardingBackground(style: .ember)
        MainTabBar(selection: $tab)
    }
    .preferredColorScheme(.dark)
}
