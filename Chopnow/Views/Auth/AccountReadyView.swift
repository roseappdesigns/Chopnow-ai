//
//  AccountReadyView.swift
//  Chopnow
//

import SwiftUI

/// A5 · "You're in". Spice gathers into the Chopnow mark and the account details are confirmed.
struct AccountReadyView: View {
    let viewModel: AccountViewModel
    let onFinish: () -> Void

    @State private var orbState: SpiceOrbState = .thinking
    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            SpiceOrbView(state: orbState)
                .frame(width: 260, height: 260)

            Text("You’re in, \(viewModel.firstName)")
                .font(.jakarta(.bold, size: 28, relativeTo: .title))
                .foregroundStyle(Color.chopTextPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .staggeredEntrance(isVisible: hasAppeared, index: 4)

            Text("Your account is ready. Spice already has your first picks.")
                .font(.jakarta(.regular, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .padding(.horizontal, 40)
                .padding(.top, 8)
                .staggeredEntrance(isVisible: hasAppeared, index: 5)

            detailsCard
                .padding(.horizontal, 16)
                .padding(.top, 28)
                .staggeredEntrance(isVisible: hasAppeared, index: 7)

            Spacer(minLength: 16)
            Spacer(minLength: 0)

            PrimaryButton(title: "See my first picks", action: onFinish)
                .padding(.horizontal, 16)
                .padding(.bottom, 7)
                .staggeredEntrance(isVisible: hasAppeared, index: 10)
        }
        .onAppear {
            hasAppeared = true
        }
        .task {
            // Let the sparks swirl for a moment, then gather into the mark.
            try? await Task.sleep(for: .seconds(0.7))
            orbState = .done
        }
        .sensoryFeedback(.success, trigger: orbState == .done)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            detailRow(label: "Email", value: viewModel.email) {
                if viewModel.preferences.ordersAndDelivery {
                    SuccessChip(text: "Updates on")
                }
            }

            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)
                .padding(.vertical, 14)

            detailRow(label: "Phone", value: viewModel.displayPhone) {
                SuccessChip(text: "Verified")
            }
        }
        .padding(20)
        .background(Color(hex: 0x1A1412).opacity(0.8), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(.white.opacity(0.1), lineWidth: 1)
        }
    }

    private func detailRow(label: LocalizedStringResource, value: String, @ViewBuilder chip: () -> some View) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)

                Text(verbatim: value)
                    .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Color.chopTextPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Spacer(minLength: 0)

            chip()
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @State var viewModel: AccountViewModel = {
        let viewModel = AccountViewModel()
        viewModel.email = "amina.n@gmail.com"
        viewModel.phoneText = "772123456"
        viewModel.firstName = "Amina"
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        AccountReadyView(viewModel: viewModel) {}
    }
    .preferredColorScheme(.dark)
}
