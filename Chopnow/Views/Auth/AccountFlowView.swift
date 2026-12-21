//
//  AccountFlowView.swift
//  Chopnow
//

import SwiftUI

/// Account creation after onboarding: email, phone verification, name, then a welcome.
struct AccountFlowView: View {
    /// Called when the person goes back from the first screen.
    var onBack: () -> Void = {}
    /// Called when the person leaves the welcome screen.
    var onFinish: () -> Void = {}

    @State private var viewModel: AccountViewModel

    init(
        viewModel: AccountViewModel = AccountViewModel(),
        onBack: @escaping () -> Void = {},
        onFinish: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onBack = onBack
        self.onFinish = onFinish
    }

    var body: some View {
        ZStack {
            OnboardingBackground(style: .ember)

            Group {
                switch viewModel.step {
                case .email:
                    CreateAccountView(viewModel: viewModel, onBack: goBack)
                case .phone:
                    VerifyPhoneView(viewModel: viewModel, onBack: goBack)
                case .code:
                    EnterCodeView(viewModel: viewModel, onBack: goBack)
                case .profile:
                    ProfileSetupView(viewModel: viewModel, onBack: goBack)
                case .ready:
                    AccountReadyView(viewModel: viewModel, onFinish: onFinish)
                }
            }
            // Screens slide in from the side the person is heading towards.
            .transition(
                .asymmetric(
                    insertion: .move(edge: viewModel.isMovingBack ? .leading : .trailing).combined(with: .opacity),
                    removal: .move(edge: viewModel.isMovingBack ? .trailing : .leading).combined(with: .opacity)
                )
            )
        }
        .animation(.smooth(duration: 0.45), value: viewModel.step)
        .preferredColorScheme(.dark)
    }

    private func goBack() {
        if !viewModel.goBack() {
            onBack()
        }
    }
}

#Preview {
    AccountFlowView()
}
