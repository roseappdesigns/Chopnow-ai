//
//  FirstPicksSummaryView.swift
//  Chopnow
//

import SwiftUI

/// O10 · "Spice is cooking your first picks". Spice thinks while it reads back what it has
/// learned, then settles into the Chopnow mark and hands over to the app.
struct FirstPicksSummaryView: View {
    let viewModel: OnboardingViewModel
    let spiceNamespace: Namespace.ID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var orbState: SpiceOrbState = .idle
    @State private var hasAppeared = false
    /// How many summary lines have been ticked off so far.
    @State private var checkedCount = 0

    var body: some View {
        // Read once, so the list cannot change while it is being ticked off.
        let lines = viewModel.summaryLines

        VStack(spacing: 0) {
            Spacer(minLength: 0)

            SpiceOrbView(state: orbState)
                .frame(width: 240, height: 240)
                .matchedGeometryEffect(id: SpiceGeometryID.spice, in: spiceNamespace)

            Text(orbState == .done ? "Your first picks are ready" : "Spice is cooking your first picks")
                .font(.jakarta(.bold, size: 28, relativeTo: .title))
                .foregroundStyle(Color.chopTextPrimary)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
                .frame(minHeight: 72)
                .padding(.horizontal, 40)
                .staggeredEntrance(isVisible: hasAppeared, index: 1)

            Text(verbatim: viewModel.summarySubtitle)
                .font(.jakarta(.regular, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .padding(.horizontal, 40)
                .padding(.top, 8)
                .staggeredEntrance(isVisible: hasAppeared, index: 2)

            if !lines.isEmpty {
                summaryCard(lines)
                    .padding(.horizontal, 16)
                    .padding(.top, 28)
                    .staggeredEntrance(isVisible: hasAppeared, index: 4)
            }

            Spacer(minLength: 16)
            Spacer(minLength: 0)

            Text("You can change any of this in Profile")
                .font(.jakarta(.regular, size: 12, relativeTo: .caption))
                .foregroundStyle(Color.chopTextSecondary.opacity(0.7))
                .padding(.bottom, 16)
                .staggeredEntrance(isVisible: hasAppeared, index: 6)
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            hasAppeared = true
        }
        .task {
            await cook(lineCount: lines.count)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: checkedCount)
        .sensoryFeedback(.success, trigger: orbState == .done)
    }

    // MARK: - Summary

    private func summaryCard(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Your taste, so far")
                .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.bottom, 6)

            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                SummaryRow(text: line, isChecked: index < checkedCount)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0x1A1412).opacity(0.8), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(.white.opacity(0.1), lineWidth: 1)
        }
    }

    // MARK: - Sequence

    /// Thinks, ticks off each line, settles into the mark, then finishes onboarding.
    private func cook(lineCount: Int) async {
        do {
            try await Task.sleep(for: .seconds(0.5))
            orbState = .thinking
            try await Task.sleep(for: .seconds(reduceMotion ? 0.4 : 1.1))

            for count in 0..<lineCount {
                withAnimation(.spring(duration: 0.45, bounce: 0.3)) {
                    checkedCount = count + 1
                }
                try await Task.sleep(for: .seconds(0.55))
            }

            try await Task.sleep(for: .seconds(0.5))
            withAnimation(.easeInOut(duration: 0.4)) {
                orbState = .done
            }
            try await Task.sleep(for: .seconds(1.8))
            viewModel.advance()
        } catch {
            // The screen was dismissed; stop.
        }
    }
}

/// One thing Spice has learned. The tick fills in when Spice has taken it into account.
private struct SummaryRow: View {
    let text: String
    let isChecked: Bool

    private struct Pop {
        var scale = 1.0
    }

    var body: some View {
        HStack(spacing: 12) {
            KeyframeAnimator(initialValue: Pop(), trigger: isChecked) { pop in
                Circle()
                    .fill(.white.opacity(0.1))
                    .overlay {
                        Circle()
                            .fill(LinearGradient.chopBrand)
                            .opacity(isChecked ? 1 : 0)
                    }
                    .overlay {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.white)
                            .opacity(isChecked ? 1 : 0)
                    }
                    .frame(width: 24, height: 24)
                    .scaleEffect(pop.scale)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    SpringKeyframe(1.3, duration: 0.18, spring: .snappy)
                    SpringKeyframe(1, duration: 0.35, spring: .bouncy)
                }
            }
            .accessibilityHidden(true)

            Text(verbatim: text)
                .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary.opacity(isChecked ? 1 : 0.55))
        }
        .frame(minHeight: 40)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @Namespace var namespace
    @Previewable @State var viewModel = OnboardingViewModel(placeService: SampleDeliveryPlaceService())
    @Previewable @State var isReady = false

    ZStack {
        OnboardingBackground(style: .ember)
        if isReady {
            FirstPicksSummaryView(viewModel: viewModel, spiceNamespace: namespace)
        }
    }
    .preferredColorScheme(.dark)
    .task {
        // Answer every question the way the design does, then show the summary.
        viewModel.skip()
        viewModel.toggle(.rolex)
        viewModel.toggle(.luwombo)
        viewModel.toggle(.muchomo)
        viewModel.toggle(.noPork)
        viewModel.advance()
        viewModel.advance()
        await viewModel.requestLocation()
        viewModel.advance()
        isReady = true
    }
}
