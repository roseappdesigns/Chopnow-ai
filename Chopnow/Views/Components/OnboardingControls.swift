//
//  OnboardingControls.swift
//  Chopnow
//

import SwiftUI

// MARK: - Primary button

/// The full-width mandarin call-to-action at the bottom of each onboarding screen.
struct PrimaryButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                .foregroundStyle(.white)
                .contentTransition(.interpolate)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
        }
        .buttonStyle(PrimaryButtonStyle())
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Capsule()
                    .fill(LinearGradient.chopBrand)
                    // A soft highlight along the top edge gives the pill some depth.
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.35), .white.opacity(0)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(color: .chopMandarinDeep.opacity(0.45), radius: 18, y: 8)
            }
            .brightness(configuration.isPressed ? -0.06 : 0)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.3), value: configuration.isPressed)
    }
}

// MARK: - Translucent buttons

/// A small translucent capsule button, used for "Skip".
struct GlassCapsuleButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.jakarta(.medium, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.horizontal, 14)
                .frame(minHeight: 34)
                .background(.white.opacity(0.08), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 1)
                }
                // Keep a comfortable tap target around the small capsule.
                .contentShape(Rectangle().inset(by: -6))
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

/// A round translucent icon button, used for "Back".
struct GlassIconButton: View {
    let systemImage: String
    let accessibilityLabel: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.chopTextPrimary)
                .frame(width: 40, height: 40)
                .background(.white.opacity(0.08), in: Circle())
                .overlay {
                    Circle().strokeBorder(.white.opacity(0.14), lineWidth: 1)
                }
                .contentShape(Rectangle().inset(by: -4))
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel(Text(accessibilityLabel))
    }
}

/// Shrinks its label slightly while pressed.
struct PressScaleButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.94

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .animation(.spring(duration: 0.25, bounce: 0.35), value: configuration.isPressed)
    }
}

// MARK: - Page indicator

/// Dots for the intro pages. The active dot is a mandarin pill that slides between positions.
struct PageIndicator: View {
    let count: Int
    let index: Int

    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { position in
                let isActive = position == index

                Capsule()
                    .fill(.white.opacity(0.25))
                    .frame(width: isActive ? 22 : 7, height: 7)
                    .overlay {
                        if isActive {
                            // One pill shared by all positions, so it glides instead of cross-fading.
                            Capsule()
                                .fill(LinearGradient.chopBrand)
                                .matchedGeometryEffect(id: "activePage", in: namespace)
                        }
                    }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(index + 1) of \(count)")
    }
}

// MARK: - Spice badge

/// A miniature Spice orb that marks anything Spice says.
struct SpiceBadge: View {
    /// The diameter of the orb's sphere of sparks.
    var size: CGFloat = 24

    /// The full orb view is this many times wider than its resting sphere of sparks,
    /// so the orb is drawn larger than the badge and its glow spills past the edges.
    private static let orbToSphereRatio: CGFloat = 2.9

    var body: some View {
        Color.clear
            .frame(width: size, height: size)
            .overlay {
                SpiceOrbView(state: .idle, sparkCount: 48, sparkScale: 2.0)
                    .frame(width: size * Self.orbToSphereRatio, height: size * Self.orbToSphereRatio)
                    .allowsHitTesting(false)
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 28) {
        HStack(spacing: 16) {
            GlassIconButton(systemImage: "chevron.left", accessibilityLabel: "Back") {}
            SpiceBadge()
            GlassCapsuleButton(title: "Skip") {}
        }
        PageIndicator(count: 3, index: 1)
        PrimaryButton(title: "Continue") {}
    }
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.chopCanvas)
}
