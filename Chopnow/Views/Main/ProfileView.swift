//
//  ProfileView.swift
//  Chopnow
//

import SwiftUI

/// R7 · Profile. Who the person is, what Spice has learned about their taste, and settings.
struct ProfileView: View {
    let session: AppSession
    /// Opens another part of the app.
    let open: (MainRoute) -> Void
    let onSignOut: () -> Void

    @State private var hasAppeared = false
    @State private var isConfirmingSignOut = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Profile")
                        .font(.jakarta(.bold, size: 32, relativeTo: .largeTitle))
                        .foregroundStyle(Color.chopTextPrimary)
                        .accessibilityAddTraits(.isHeader)

                    Spacer()

                    GlassIconButton(systemImage: "gearshape", accessibilityLabel: "Settings") {
                        open(.settings)
                    }
                }
                .padding(.top, 8)

                identityCard
                    .padding(.top, 16)
                    .staggeredEntrance(isVisible: hasAppeared, index: 0)

                tasteCard
                    .padding(.top, 14)
                    .staggeredEntrance(isVisible: hasAppeared, index: 2)

                settingsList
                    .padding(.top, 14)
                    .staggeredEntrance(isVisible: hasAppeared, index: 4)

                Button("Sign out") {
                    isConfirmingSignOut = true
                }
                .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopBrandText)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
                .padding(.bottom, 24)
                .staggeredEntrance(isVisible: hasAppeared, index: 6)
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            hasAppeared = true
        }
        .confirmationDialog("Sign out of Chopnow?", isPresented: $isConfirmingSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive, action: onSignOut)
        }
    }

    // MARK: - Identity

    private var identityCard: some View {
        HStack(spacing: 14) {
            Text(verbatim: String(session.firstName.prefix(1)).uppercased())
                .font(.jakarta(.bold, size: 18, relativeTo: .headline))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(LinearGradient.chopBrand, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: session.firstName)
                    .font(.jakarta(.semibold, size: 18, relativeTo: .headline))
                    .foregroundStyle(Color.chopTextPrimary)

                Text(verbatim: "\(session.email) · ··· \(session.phoneDigits.suffix(4))")
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 0)

            LinkButton(title: "Edit") {
                open(.editProfile)
            }
        }
        .padding(14)
        .chopCard()
    }

    // MARK: - Taste

    private var tasteCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                SpiceBadge(size: 24)

                Text("Your taste, learned by Spice")
                    .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                    .foregroundStyle(.white)
            }

            if !session.tasteTags.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(session.tasteTags, id: \.self) { tag in
                            Text(verbatim: tag)
                                .font(.jakarta(.medium, size: 14, relativeTo: .subheadline))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(.white.opacity(0.16), in: Capsule())
                                .overlay {
                                    Capsule().strokeBorder(.white.opacity(0.3), lineWidth: 1)
                                }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
            }

            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Heat")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(.white.opacity(0.8))

                    HeatMeter(level: hasAppeared ? 4 : 0)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Heat")
                .accessibilityValue("4 out of 5")

                VStack(alignment: .leading, spacing: 4) {
                    Text("Usual budget")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(.white.opacity(0.8))

                    Text(verbatim: session.budgetTitle.map { "UGX \($0)" } ?? String(localized: "Not set"))
                        .font(.jakarta(.bold, size: 17, relativeTo: .headline))
                        .foregroundStyle(.white)
                }
                .accessibilityElement(children: .combine)
            }

            Text(verbatim: basis)
                .font(.jakarta(.regular, size: 12, relativeTo: .caption))
                .foregroundStyle(.white.opacity(0.75))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.chopMandarinLight.opacity(0.9), Color.chopMandarinDeep.opacity(0.55), Color(hex: 0x3A1E14)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(.white.opacity(0.2), lineWidth: 1)
        }
    }

    /// What Spice's picture of the person rests on.
    private var basis: String {
        let count = session.pastOrders.count
        if count == 0 {
            return String(localized: "Based on your answers so far")
        }
        if count == 1 {
            return String(localized: "Based on your answers and 1 order")
        }
        return String(localized: "Based on your answers and \(count) orders")
    }

    // MARK: - Settings

    private var settingsList: some View {
        VStack(spacing: 0) {
            SettingsRow(title: "Addresses", value: session.placeName) {
                open(.addresses)
            }
            rowDivider
            SettingsRow(title: "Payment", value: session.payment.label) {
                open(.payment)
            }
            rowDivider
            SettingsRow(
                title: "Email updates",
                value: String(localized: session.emailPreferences.ordersAndDelivery ? "On" : "Off")
            ) {
                open(.emailUpdates)
            }
            rowDivider
            SettingsRow(title: "Help & support", value: nil) {
                open(.help(session.orders.first?.id))
            }
        }
        .chopCard()
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(.white.opacity(0.08))
            .frame(height: 1)
    }
}

/// Five bars showing how much heat the person likes. The bars fill in one after another.
private struct HeatMeter: View {
    let level: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(index < level ? 1 : 0.3))
                    .frame(width: 26, height: 6)
                    .animation(.easeOut(duration: 0.3).delay(0.3 + Double(index) * 0.1), value: level)
            }
        }
    }
}

private struct SettingsRow: View {
    let title: LocalizedStringResource
    let value: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.jakarta(.regular, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextPrimary)

                Spacer(minLength: 8)

                if let value {
                    Text(verbatim: value)
                        .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopTextSecondary)
                        .lineLimit(1)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.chopTextSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ZStack {
        OnboardingBackground(style: .ember)
        ProfileView(session: .sample(withPastOrder: true), open: { _ in }, onSignOut: {})
    }
    .preferredColorScheme(.dark)
}
