//
//  IntroView.swift
//  Chopnow
//

import SwiftUI

/// O2–O4 · The three intro pages. Each page has an animated hero, a headline and a short
/// explanation; the Skip button, page dots and primary button stay put between pages.
struct IntroView: View {
    let viewModel: OnboardingViewModel
    let spiceNamespace: Namespace.ID

    /// The size the hero illustrations are designed at. They scale down to fit smaller screens.
    private static let heroDesignSize = CGSize(width: 402, height: 440)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                GlassCapsuleButton(title: "Skip") {
                    withAnimation(.smooth(duration: 0.6)) {
                        viewModel.skip()
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)

            hero

            copy

            PageIndicator(count: viewModel.introPages.count, index: viewModel.introPage.rawValue)
                .padding(.top, 50)

            PrimaryButton(title: viewModel.isOnLastIntroPage ? "Get started" : "Continue") {
                withAnimation(.spring(duration: 0.65, bounce: 0.16)) {
                    viewModel.advance()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 33)
            .padding(.bottom, 7)
        }
        .contentShape(Rectangle())
        .gesture(pageSwipe)
        .sensoryFeedback(.selection, trigger: viewModel.introPage)
    }

    // MARK: - Hero

    private var hero: some View {
        GeometryReader { proxy in
            let design = Self.heroDesignSize
            // Shrink to fit small screens; grow a little on large ones so the hero does not look lost.
            let scale = min(1.2, proxy.size.width / design.width, proxy.size.height / design.height)

            ZStack {
                switch viewModel.introPage {
                case .crave:
                    CraveHeroView(spiceNamespace: spiceNamespace)
                        .transition(.opacity)
                case .picks:
                    PicksHeroView(suggestions: viewModel.suggestions, spiceNamespace: spiceNamespace)
                        .transition(.opacity)
                case .track:
                    TrackHeroView(spiceNamespace: spiceNamespace)
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
            }
            .frame(width: design.width, height: design.height)
            .scaleEffect(scale)
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    // MARK: - Copy

    private var copy: some View {
        VStack(spacing: 10) {
            Text(viewModel.introPage.title)
                .font(.jakarta(.bold, size: 28, relativeTo: .title))
                .foregroundStyle(Color.chopTextPrimary)

            Text(viewModel.introPage.subtitle)
                .font(.jakarta(.regular, size: 17, relativeTo: .body))
                .foregroundStyle(Color.chopTextSecondary)
                .lineSpacing(3)
        }
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 28)
        // Each page's copy blurs out as the next blurs in.
        .id(viewModel.introPage)
        .transition(.blurReplace)
        .frame(maxWidth: .infinity)
        .frame(height: 140)
    }

    // MARK: - Swipe

    /// Swipe left for the next page and right for the previous one.
    private var pageSwipe: some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { value in
                let horizontal = value.translation.width
                guard abs(horizontal) > abs(value.translation.height) * 1.5 else { return }

                withAnimation(.spring(duration: 0.65, bounce: 0.16)) {
                    if horizontal < 0 {
                        viewModel.advance()
                    } else {
                        viewModel.goBack()
                    }
                }
            }
    }
}

#Preview {
    @Previewable @Namespace var namespace
    @Previewable @State var viewModel: OnboardingViewModel = {
        let viewModel = OnboardingViewModel()
        viewModel.finishSplash()
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        IntroView(viewModel: viewModel, spiceNamespace: namespace)
    }
    .preferredColorScheme(.dark)
}
