//
//  BudgetQuestionView.swift
//  Chopnow
//

import SwiftUI

/// O6 · "What do you usually spend?" A carousel of budget cards; the one in the middle is the answer.
struct BudgetQuestionView: View {
    @Bindable var viewModel: OnboardingViewModel
    let spiceNamespace: Namespace.ID

    @State private var hasAppeared = false
    /// The card the carousel is resting on. Mirrors `viewModel.highlightedBudget`.
    @State private var scrolledBudget: BudgetRange?

    private static let cardSize = CGSize(width: 230, height: 295)

    var body: some View {
        VStack(spacing: 0) {
            QuestionTopBar(viewModel: viewModel)
                .padding(.horizontal, 16)

            SpiceQuestionHeader(
                title: "What do you usually spend?",
                subtitle: "Per meal, delivered. Change it any time.",
                spiceNamespace: spiceNamespace
            )
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .staggeredEntrance(isVisible: hasAppeared, index: 0)

            Spacer(minLength: 12)

            carousel
                .staggeredEntrance(isVisible: hasAppeared, index: 2)

            PageIndicator(count: viewModel.budgets.count, index: highlightedIndex)
                .animation(.spring(duration: 0.4, bounce: 0.3), value: highlightedIndex)
                .padding(.top, 22)
                .staggeredEntrance(isVisible: hasAppeared, index: 4)

            spiceNote
                .padding(.horizontal, 32)
                .padding(.top, 22)
                .staggeredEntrance(isVisible: hasAppeared, index: 5)

            Spacer(minLength: 12)

            PrimaryButton(title: "Continue") {
                withAnimation(.smooth(duration: 0.5)) {
                    viewModel.advance()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 7)
        }
        .onAppear {
            scrolledBudget = viewModel.highlightedBudget
            hasAppeared = true
        }
        .onChange(of: scrolledBudget) { _, budget in
            if let budget {
                viewModel.highlightedBudget = budget
            }
        }
        .sensoryFeedback(.selection, trigger: viewModel.highlightedBudget)
    }

    private var highlightedIndex: Int {
        viewModel.budgets.firstIndex(of: viewModel.highlightedBudget) ?? 0
    }

    // MARK: - Carousel

    private var carousel: some View {
        GeometryReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(viewModel.budgets) { budget in
                        BudgetCard(
                            budget: budget,
                            isHighlighted: budget == viewModel.highlightedBudget
                        )
                        .frame(width: Self.cardSize.width, height: Self.cardSize.height)
                        // Cards shrink and dim as they leave the middle.
                        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                            content
                                .scaleEffect(phase.isIdentity ? 1 : 0.84)
                                .opacity(phase.isIdentity ? 1 : 0.45)
                        }
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.5, bounce: 0.2)) {
                                scrolledBudget = budget
                            }
                        }
                        .id(budget)
                    }
                }
                .scrollTargetLayout()
            }
            // Side margins leave room for the neighbouring cards to peek in.
            .contentMargins(.horizontal, max((proxy.size.width - Self.cardSize.width) / 2, 0), for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $scrolledBudget, anchor: .center)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
        .frame(height: Self.cardSize.height)
    }

    // MARK: - Spice's note

    private var spiceNote: some View {
        Text(verbatim: viewModel.budgetNote)
            .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
            .foregroundStyle(Color.chopTextSecondary)
            .multilineTextAlignment(.center)
            .lineSpacing(3)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .top)
            // The words melt into the note for the new range.
            .id(viewModel.highlightedBudget)
            .transition(.blurReplace)
            .animation(.smooth(duration: 0.35), value: viewModel.highlightedBudget)
    }
}

// MARK: - Card

/// One budget range: a dish that fits it, the range, and what it usually buys.
private struct BudgetCard: View {
    let budget: BudgetRange
    let isHighlighted: Bool

    var body: some View {
        VStack(spacing: 0) {
            suggestedPill
                .opacity(budget == .suggested ? 1 : 0)
                .padding(.top, 16)

            // The plate sits on a pale tile, like a dish on a table.
            DishPhoto(imageName: budget.imageName)
                .clipShape(Circle())
                .padding(9)
                .frame(width: 140, height: 140)
                .background(Color(hex: 0xF1EEE8), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.top, 12)

            Text(budget.title)
                .font(.jakarta(.bold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Color.chopTextPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .padding(.top, 10)

            Text(budget.caption)
                .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextSecondary)
                .padding(.top, 2)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0x1E1512).opacity(0.85), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(
                    isHighlighted ? Color.chopMandarin : .white.opacity(0.12),
                    lineWidth: isHighlighted ? 1.5 : 1
                )
        }
        .shadow(color: .chopMandarin.opacity(isHighlighted ? 0.22 : 0), radius: 22, y: 8)
        .animation(.easeInOut(duration: 0.25), value: isHighlighted)
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(Text(budget.title)), \(Text(budget.caption))"))
        .accessibilityValue(budget == .suggested ? Text("Suggested for you") : Text(verbatim: ""))
        .accessibilityAddTraits(isHighlighted ? [.isButton, .isSelected] : .isButton)
    }

    private var suggestedPill: some View {
        HStack(spacing: 6) {
            SpiceBadge(size: 13)

            Text("Suggested for you")
                .font(.jakarta(.medium, size: 12, relativeTo: .caption))
                .foregroundStyle(Color.chopBrandText)
        }
        .padding(.leading, 8)
        .padding(.trailing, 11)
        .frame(height: 26)
        .background(Color.chopBrandTint.opacity(0.9), in: Capsule())
    }
}

#Preview {
    @Previewable @Namespace var namespace
    @Previewable @State var viewModel: OnboardingViewModel = {
        let viewModel = OnboardingViewModel(placeService: SampleDeliveryPlaceService())
        viewModel.skip()
        viewModel.advance()
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        BudgetQuestionView(viewModel: viewModel, spiceNamespace: namespace)
    }
    .preferredColorScheme(.dark)
}
