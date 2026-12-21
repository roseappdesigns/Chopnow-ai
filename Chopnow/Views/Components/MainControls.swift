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
