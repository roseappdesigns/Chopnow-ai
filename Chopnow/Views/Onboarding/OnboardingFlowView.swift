//
//  OnboardingFlowView.swift
//  Chopnow
//

import SwiftUI

/// Identifiers for views that morph into each other across onboarding screens.
enum SpiceGeometryID: Hashable {
    /// Spice itself: the logo orb on the splash, the big orb on the first intro page,
    /// and the small Spice badge on every screen after that.
    case spice
}

/// The first-launch experience: splash, three intro pages, the taste, budget and location
/// questions, then a summary of what Spice has learned.
struct OnboardingFlowView: View {
    /// Called when the person finishes or skips the last step.
    var onFinish: () -> Void = {}

    @State private var viewModel: OnboardingViewModel

    /// Pass a view model to keep the answers alive after this view goes away.
    init(viewModel: OnboardingViewModel = OnboardingViewModel(), onFinish: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onFinish = onFinish
    }
    @Namespace private var spiceNamespace

    var body: some View {
        ZStack {
            OnboardingBackground(style: viewModel.step == .splash ? .brand : .ember)

            switch viewModel.step {
            case .splash:
                SplashView(spiceNamespace: spiceNamespace) {
                    withAnimation(.smooth(duration: 0.9)) {
                        viewModel.finishSplash()
                    }
                }
                .transition(.opacity)

            case .intro:
                IntroView(viewModel: viewModel, spiceNamespace: spiceNamespace)
                    .transition(.opacity)

            case .taste:
                TasteQuestionView(viewModel: viewModel, spiceNamespace: spiceNamespace)
                    .transition(.opacity)

            case .budget:
                BudgetQuestionView(viewModel: viewModel, spiceNamespace: spiceNamespace)
                    .transition(.opacity)

            case .location:
                LocationAskView(viewModel: viewModel, spiceNamespace: spiceNamespace)
                    .transition(.opacity)

            case .deliveryPlace:
                if let place = viewModel.deliveryPlace {
                    DeliveryPlaceView(viewModel: viewModel, place: place, spiceNamespace: spiceNamespace)
                        .transition(.opacity)
                }

            case .summary:
                FirstPicksSummaryView(viewModel: viewModel, spiceNamespace: spiceNamespace)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: viewModel.isFinished) { _, isFinished in
            if isFinished {
                onFinish()
            }
        }
    }
}

#Preview {
    OnboardingFlowView()
}
