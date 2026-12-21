//
//  AccountControls.swift
//  Chopnow
//

import SwiftUI

// MARK: - Top bar

/// Back on the left and, on numbered screens, "Step 1 of 3" on the right.
struct AccountTopBar: View {
    var stepNumber: Int?
    let onBack: () -> Void

    var body: some View {
        HStack {
            GlassIconButton(systemImage: "chevron.left", accessibilityLabel: "Back", action: onBack)

            Spacer()

            if let stepNumber {
                Text("Step \(stepNumber) of 3")
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
                    .contentTransition(.numericText())
            }
        }
    }
}

// MARK: - Header

/// A screen's title and the line of explanation under it.
struct AccountHeader: View {
    let title: LocalizedStringResource
    let subtitle: Text

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.jakarta(.bold, size: 30, relativeTo: .largeTitle))
                .foregroundStyle(Color.chopTextPrimary)

            subtitle
                .font(.jakarta(.regular, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextSecondary)
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Field

/// The rounded box around a text field. Its border glows mandarin while the field is focused.
struct AccountFieldBox<Content: View>: View {
    let label: LocalizedStringResource
    let isFocused: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                .foregroundStyle(Color.chopTextSecondary)

            content
                .font(.jakarta(.regular, size: 17, relativeTo: .body))
                .foregroundStyle(Color.chopTextPrimary)
                .tint(.chopMandarinLight)
                .padding(.horizontal, 18)
                .frame(minHeight: 54)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            isFocused ? Color.chopMandarinLight : .white.opacity(0.14),
                            lineWidth: isFocused ? 1.5 : 1
                        )
                }
                .shadow(color: .chopMandarin.opacity(isFocused ? 0.25 : 0), radius: 12)
                .animation(.easeInOut(duration: 0.2), value: isFocused)
        }
    }
}

// MARK: - Notice

/// A short message from the app, e.g. when a code did not match.
struct AccountNotice: View {
    let text: String?

    var body: some View {
        ZStack {
            if let text {
                Text(verbatim: text)
                    .font(.jakarta(.medium, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopBrandText)
                    .multilineTextAlignment(.center)
                    .id(text)
                    .transition(.blurReplace)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.smooth(duration: 0.3), value: text)
    }
}

// MARK: - Status chip

/// A small green chip with a tick, e.g. "Verified".
struct SuccessChip: View {
    let text: LocalizedStringResource

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark")
                .font(.system(size: 9, weight: .bold))
                .accessibilityHidden(true)

            Text(text)
                .font(.jakarta(.medium, size: 12, relativeTo: .caption))
        }
        .foregroundStyle(Color.chopSuccess)
        .padding(.horizontal, 8)
        .frame(minHeight: 22)
        .background(Color.chopSuccess.opacity(0.14), in: Capsule())
    }
}
