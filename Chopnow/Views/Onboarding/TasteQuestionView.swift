//
//  TasteQuestionView.swift
//  Chopnow
//

import SwiftUI

/// O5 · "What do you love?" The first taste question: pick favourite dishes and anything to avoid.
struct TasteQuestionView: View {
    let viewModel: OnboardingViewModel
    let spiceNamespace: Namespace.ID

    @State private var hasAppeared = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 3)

    var body: some View {
        VStack(spacing: 0) {
            QuestionTopBar(viewModel: viewModel)
                .padding(.horizontal, 16)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                        .padding(.horizontal, 16)
                        .padding(.top, 20)

                    dishGrid
                        .padding(.horizontal, 16)
                        .padding(.top, 22)

                    Text("Anything you avoid?")
                        .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                        .foregroundStyle(Color.chopTextPrimary)
                        .padding(.horizontal, 16)
                        .padding(.top, 30)

                    restrictionChips
                        .padding(.top, 10)

                    tasteNote
                        .padding(.top, 34)
                        .padding(.bottom, 16)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)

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
            hasAppeared = true
        }
        .sensoryFeedback(.selection, trigger: viewModel.selectedDishIDs)
        .sensoryFeedback(.selection, trigger: viewModel.selectedRestrictions)
    }

    // MARK: - Header

    private var header: some View {
        SpiceQuestionHeader(
            title: "What do you love?",
            subtitle: "Pick a few favourites. I’ll learn your taste from them.",
            spiceNamespace: spiceNamespace
        )
        .staggeredEntrance(isVisible: hasAppeared, index: 0)
    }

    // MARK: - Dishes

    private var dishGrid: some View {
        LazyVGrid(columns: columns, spacing: 24) {
            ForEach(Array(viewModel.dishes.enumerated()), id: \.element.id) { index, dish in
                DishTile(dish: dish, isSelected: viewModel.isSelected(dish)) {
                    withAnimation(.spring(duration: 0.45, bounce: 0.35)) {
                        viewModel.toggle(dish)
                    }
                }
                .staggeredEntrance(isVisible: hasAppeared, index: index + 1)
            }

            MoreDishesTile()
                .staggeredEntrance(isVisible: hasAppeared, index: viewModel.dishes.count + 1)
        }
    }

    // MARK: - Restrictions

    private var restrictionChips: some View {
        // Scrolls sideways if the chips do not fit, e.g. at large text sizes.
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(viewModel.restrictions) { restriction in
                    ChoiceChip(title: restriction.title, isSelected: viewModel.isSelected(restriction)) {
                        withAnimation(.spring(duration: 0.35, bounce: 0.3)) {
                            viewModel.toggle(restriction)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .staggeredEntrance(isVisible: hasAppeared, index: 8)
    }

    // MARK: - Spice's note

    @ViewBuilder
    private var tasteNote: some View {
        ZStack {
            if let note = viewModel.tasteNote {
                HStack(spacing: 8) {
                    SpiceBadge(size: 22)

                    Text(note)
                        .font(.jakarta(.medium, size: 14, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopTextPrimary)
                        // The words melt into the new note as favourites change.
                        .id(note)
                        .transition(.blurReplace)
                }
                .padding(.leading, 8)
                .padding(.trailing, 14)
                .frame(minHeight: 36)
                .background(Color.chopBrandTint.opacity(0.85), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(Color.chopMandarin.opacity(0.45), lineWidth: 1)
                }
                .transition(.scale(scale: 0.8).combined(with: .opacity))
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 36)
        .padding(.horizontal, 16)
    }
}

// MARK: - Dish tile

/// A round dish photo that can be picked as a favourite.
private struct DishTile: View {
    let dish: Dish
    let isSelected: Bool
    let action: () -> Void

    private static let diameter: CGFloat = 96

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                photo

                Text(dish.name)
                    .font(.jakarta(isSelected ? .bold : .regular, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(isSelected ? Color.chopTextPrimary : Color.chopTextSecondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.92))
        .accessibilityLabel(Text(dish.name))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var photo: some View {
        DishPhoto(imageName: dish.imageName)
            .frame(width: Self.diameter, height: Self.diameter)
            .clipShape(Circle())
            .overlay {
                Circle().strokeBorder(.white.opacity(0.18), lineWidth: 1)
            }
            // The selection ring sweeps around the photo from the top.
            .overlay {
                Circle()
                    .inset(by: 1.5)
                    .trim(from: 0, to: isSelected ? 1 : 0)
                    .stroke(Color.chopMandarin, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .shadow(color: .chopMandarin.opacity(isSelected ? 0.35 : 0), radius: 14)
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    SelectedCheckBadge()
                        .offset(x: 1, y: -1)
                        .transition(.opacity)
                }
            }
    }
}

/// The tick that pops onto a dish when it is picked.
private struct SelectedCheckBadge: View {
    /// Flipped when the badge appears, which plays the pop once.
    @State private var hasPopped = false

    private struct Pop {
        var scale = 0.2
        var rotation = -40.0
    }

    var body: some View {
        KeyframeAnimator(initialValue: Pop(), trigger: hasPopped) { pop in
            Circle()
                .fill(Color.chopMandarin)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(.white)
                }
                .frame(width: 24, height: 24)
                // A ring in the canvas colour separates the badge from the photo.
                .background {
                    Circle()
                        .fill(Color.chopCanvas)
                        .padding(-2)
                }
                .scaleEffect(pop.scale)
                .rotationEffect(.degrees(pop.rotation))
        } keyframes: { _ in
            KeyframeTrack(\.scale) {
                SpringKeyframe(1.25, duration: 0.2, spring: .snappy)
                SpringKeyframe(1, duration: 0.35, spring: .bouncy)
            }
            KeyframeTrack(\.rotation) {
                SpringKeyframe(0, duration: 0.4, spring: .bouncy)
            }
        }
        .onAppear {
            hasPopped = true
        }
        .accessibilityHidden(true)
    }
}

/// The dashed "More" tile at the end of the dish grid.
private struct MoreDishesTile: View {
    var body: some View {
        // TODO: Open the full dish list once that screen is designed.
        Button {} label: {
            VStack(spacing: 10) {
                Circle()
                    .fill(.white.opacity(0.05))
                    .overlay {
                        Circle()
                            .strokeBorder(.white.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                    }
                    .overlay {
                        Image(systemName: "plus")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(Color.chopTextPrimary.opacity(0.8))
                    }
                    .frame(width: 96, height: 96)

                Text("More")
                    .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.92))
        .accessibilityLabel("More dishes")
    }
}

#Preview {
    @Previewable @Namespace var namespace
    @Previewable @State var viewModel: OnboardingViewModel = {
        let viewModel = OnboardingViewModel()
        viewModel.skip()
        viewModel.toggle(.rolex)
        viewModel.toggle(.luwombo)
        viewModel.toggle(.muchomo)
        viewModel.toggle(.noPork)
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        TasteQuestionView(viewModel: viewModel, spiceNamespace: namespace)
    }
    .preferredColorScheme(.dark)
}
