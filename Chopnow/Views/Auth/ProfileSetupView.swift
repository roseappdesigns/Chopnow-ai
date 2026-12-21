//
//  ProfileSetupView.swift
//  Chopnow
//

import SwiftUI

/// A4 · "What should Spice call you?" A first name and which emails to send.
struct ProfileSetupView: View {
    @Bindable var viewModel: AccountViewModel
    let onBack: () -> Void

    @State private var hasAppeared = false
    @FocusState private var isNameFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            AccountTopBar(onBack: onBack)
                .padding(.horizontal, 16)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    AccountHeader(
                        title: "What should Spice call you?",
                        subtitle: Text("Just your first name is fine.")
                    )
                    .padding(.top, 20)
                    .staggeredEntrance(isVisible: hasAppeared, index: 0)

                    AccountFieldBox(label: "First name", isFocused: isNameFocused) {
                        TextField("", text: $viewModel.firstName)
                            .textContentType(.givenName)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .focused($isNameFocused)
                            .accessibilityLabel("First name")
                    }
                    .padding(.top, 22)
                    .staggeredEntrance(isVisible: hasAppeared, index: 2)

                    Text("Email updates to \(viewModel.email)")
                        .font(.jakarta(.medium, size: 12, relativeTo: .caption))
                        .textCase(.uppercase)
                        .kerning(0.6)
                        .foregroundStyle(Color.chopTextSecondary)
                        .padding(.leading, 8)
                        .padding(.top, 28)
                        .staggeredEntrance(isVisible: hasAppeared, index: 3)

                    emailToggles
                        .padding(.top, 12)
                        .staggeredEntrance(isVisible: hasAppeared, index: 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)

            AccountNotice(text: viewModel.notice)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)

            PrimaryButton(title: viewModel.isWorking ? "Finishing…" : "Finish") {
                isNameFocused = false
                Task {
                    await viewModel.finish()
                }
            }
            .disabled(!viewModel.canFinish || viewModel.isWorking)
            .opacity(viewModel.canFinish ? 1 : 0.5)
            .animation(.easeInOut(duration: 0.2), value: viewModel.canFinish)
            .padding(.horizontal, 16)
            .padding(.bottom, 7)
            .staggeredEntrance(isVisible: hasAppeared, index: 6)
        }
        .onAppear {
            hasAppeared = true
            isNameFocused = viewModel.firstName.isEmpty
        }
        .sensoryFeedback(.selection, trigger: viewModel.preferences)
    }

    private var emailToggles: some View {
        VStack(spacing: 0) {
            EmailToggleRow(
                title: "Orders and delivery",
                detail: "Receipts, rider on the way, delivered",
                isOn: $viewModel.preferences.ordersAndDelivery
            )
            rowDivider
            EmailToggleRow(
                title: "Spice’s weekly picks",
                detail: "New dishes near you",
                isOn: $viewModel.preferences.weeklyPicks
            )
            rowDivider
            EmailToggleRow(
                title: "Kitchen offers",
                detail: "Deals from places you order from",
                isOn: $viewModel.preferences.kitchenOffers
            )
        }
        .background(Color(hex: 0x1A1412).opacity(0.8), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(.white.opacity(0.1), lineWidth: 1)
        }
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(.white.opacity(0.08))
            .frame(height: 1)
    }
}

private struct EmailToggleRow: View {
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextPrimary)

                Text(detail)
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
            }
        }
        .tint(.chopMandarin)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

#Preview {
    @Previewable @State var viewModel: AccountViewModel = {
        let viewModel = AccountViewModel()
        viewModel.email = "amina.n@gmail.com"
        viewModel.firstName = "Amina"
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        ProfileSetupView(viewModel: viewModel) {}
    }
    .preferredColorScheme(.dark)
}
