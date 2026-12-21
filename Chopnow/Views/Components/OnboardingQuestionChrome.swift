//
//  OnboardingQuestionChrome.swift
//  Chopnow
//

import SwiftUI

// MARK: - Top bar

/// Back, progress and Skip, shown at the top of every onboarding question.
struct QuestionTopBar: View {
    let viewModel: OnboardingViewModel

    /// Starts at the previous screen's progress and grows to this screen's.
    @State private var progress: Double?

    var body: some View {
        HStack(spacing: 18) {
            GlassIconButton(systemImage: "chevron.left", accessibilityLabel: "Back") {
                withAnimation(.smooth(duration: 0.55)) {
                    viewModel.goBack()
                }
            }

            QuestionProgressBar(progress: progress ?? viewModel.previousQuestionProgress)

            GlassCapsuleButton(title: "Skip") {
                withAnimation(.smooth(duration: 0.5)) {
                    viewModel.skip()
                }
            }
        }
        .onAppear {
            // Capture this screen's own value, so the bar holds still while the screen fades out.
            let target = viewModel.questionProgress
            progress = viewModel.previousQuestionProgress
            withAnimation(.spring(duration: 0.9, bounce: 0.15).delay(0.25)) {
                progress = target
            }
        }
    }
}

/// The thin bar showing how far through the questions the person is.
struct QuestionProgressBar: View {
    let progress: Double

    var body: some View {
        Capsule()
            .fill(.white.opacity(0.15))
            .frame(height: 5)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(LinearGradient.chopBrand)
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement()
            .accessibilityLabel("Question progress")
            .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

// MARK: - Header

/// "Spice asks", then the question and an optional line of explanation.
struct SpiceQuestionHeader: View {
    var eyebrow: LocalizedStringResource = "Spice asks"
    let title: LocalizedStringResource
    var subtitle: LocalizedStringResource?
    let spiceNamespace: Namespace.ID

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                SpiceBadge(size: 24)
                    .matchedGeometryEffect(id: SpiceGeometryID.spice, in: spiceNamespace)

                Text(eyebrow)
                    .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
            }

            Text(title)
                .font(.jakarta(.bold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.top, 12)

            if let subtitle {
                Text(subtitle)
                    .font(.jakarta(.regular, size: 17, relativeTo: .body))
                    .foregroundStyle(Color.chopTextSecondary)
                    .padding(.top, 8)
            }
        }
        .minimumScaleFactor(0.85)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Chip

/// A pill that toggles between a translucent outline and the brand gradient.
struct ChoiceChip: View {
    let title: Text
    let isSelected: Bool
    let action: () -> Void

    init(title: LocalizedStringResource, isSelected: Bool, action: @escaping () -> Void) {
        self.title = Text(title)
        self.isSelected = isSelected
        self.action = action
    }

    /// A chip whose title is already in the person's language, like a place name.
    init(verbatim title: String, isSelected: Bool, action: @escaping () -> Void) {
        self.title = Text(verbatim: title)
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            title
                .font(.jakarta(isSelected ? .semibold : .regular, size: 14, relativeTo: .subheadline))
                .foregroundStyle(isSelected ? .white : Color.chopTextPrimary.opacity(0.85))
                .lineLimit(1)
                .padding(.horizontal, 15)
                .frame(minHeight: 36)
                .background {
                    Capsule()
                        .fill(.white.opacity(0.08))
                        .overlay {
                            Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 1)
                        }
                    Capsule()
                        .fill(LinearGradient.chopBrand)
                        .opacity(isSelected ? 1 : 0)
                }
                .contentShape(Rectangle().inset(by: -4))
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Entrance

extension View {
    /// Fades and lifts the view into place, later for higher indices, so content arrives in sequence.
    func staggeredEntrance(isVisible: Bool, index: Int) -> some View {
        self
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible ? 0 : 18)
            .animation(.spring(duration: 0.6, bounce: 0.25).delay(0.08 + Double(index) * 0.05), value: isVisible)
    }
}
