//
//  CreateAccountView.swift
//  Chopnow
//

import SwiftUI

/// A1 · "Create your account". Apple, Google, or an email address.
struct CreateAccountView: View {
    @Bindable var viewModel: AccountViewModel
    let onBack: () -> Void

    @State private var hasAppeared = false
    @FocusState private var isEmailFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            AccountTopBar(stepNumber: 1, onBack: onBack)
                .padding(.horizontal, 16)

            ScrollView {
                VStack(spacing: 0) {
                    AccountHeader(
                        title: "Create your account",
                        subtitle: Text("Receipts and live delivery updates go to your email. Next, we’ll verify your phone.")
                    )
                    .padding(.top, 20)
                    .staggeredEntrance(isVisible: hasAppeared, index: 0)

                    VStack(spacing: 12) {
                        ProviderButton(title: "Continue with Apple", style: .apple) {
                            viewModel.choose(.apple)
                        }
                        ProviderButton(title: "Continue with Google", style: .google) {
                            viewModel.choose(.google)
                        }
                    }
                    .padding(.top, 22)
                    .staggeredEntrance(isVisible: hasAppeared, index: 2)

                    divider
                        .padding(.top, 24)
                        .staggeredEntrance(isVisible: hasAppeared, index: 3)

                    AccountFieldBox(label: "Email", isFocused: isEmailFocused) {
                        TextField("", text: $viewModel.email, prompt: Text(verbatim: "you@example.com").foregroundStyle(Color.chopTextSecondary.opacity(0.6)))
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.continue)
                            .focused($isEmailFocused)
                            .onSubmit {
                                viewModel.submitEmail()
                            }
                            .accessibilityLabel("Email")
                    }
                    .padding(.top, 20)
                    .staggeredEntrance(isVisible: hasAppeared, index: 4)

                    spiceHint
                        .padding(.top, 14)
                        .staggeredEntrance(isVisible: hasAppeared, index: 5)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)

            footer
                .padding(.horizontal, 16)
                .padding(.bottom, 7)
        }
        .onAppear {
            hasAppeared = true
        }
        .onChange(of: viewModel.email) {
            viewModel.clearNotice()
        }
    }

    private var divider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(.white.opacity(0.14)).frame(height: 1)

            Text("or use email")
                .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                .foregroundStyle(Color.chopTextSecondary)
                .fixedSize()

            Rectangle().fill(.white.opacity(0.14)).frame(height: 1)
        }
    }

    /// Spice explaining what the email is for.
    private var spiceHint: some View {
        HStack(spacing: 8) {
            SpiceBadge(size: 20)

            Text("I’ll email you when your rider is 5 min away")
                .font(.jakarta(.medium, size: 13, relativeTo: .footnote))
                .foregroundStyle(Color.chopTextPrimary)
        }
        .padding(.leading, 8)
        .padding(.trailing, 14)
        .frame(minHeight: 34)
        .background(Color.chopBrandTint.opacity(0.85), in: Capsule())
        .overlay {
            Capsule().strokeBorder(Color.chopMandarin.opacity(0.4), lineWidth: 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        VStack(spacing: 0) {
            AccountNotice(text: viewModel.notice)
                .padding(.bottom, 10)

            // The terms and sign-in lines make way for the keyboard.
            if !isEmailFocused {
                Text("By continuing you agree to Chopnow’s Terms and Privacy Policy.")
                    .font(.jakarta(.regular, size: 12, relativeTo: .caption))
                    .foregroundStyle(Color.chopTextSecondary.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                HStack(spacing: 6) {
                    Text("Already have an account?")
                        .foregroundStyle(Color.chopTextSecondary)

                    Button("Sign in") {
                        viewModel.choose(.existingAccount)
                    }
                    .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopMandarinLight)
                }
                .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                .padding(.top, 14)
                .padding(.bottom, 18)
            }

            PrimaryButton(title: "Continue") {
                viewModel.submitEmail()
            }
            .disabled(!viewModel.isEmailValid)
            .opacity(viewModel.isEmailValid ? 1 : 0.5)
            .animation(.easeInOut(duration: 0.2), value: viewModel.isEmailValid)
        }
        .animation(.smooth(duration: 0.25), value: isEmailFocused)
        .staggeredEntrance(isVisible: hasAppeared, index: 6)
    }
}

// MARK: - Provider button

/// "Continue with Apple" or "Continue with Google".
private struct ProviderButton: View {
    enum Style {
        case apple
        case google
    }

    let title: LocalizedStringResource
    let style: Style
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                switch style {
                case .apple:
                    Image(systemName: "apple.logo")
                        .font(.system(size: 18, weight: .medium))
                case .google:
                    GoogleMark()
                }

                Text(title)
                    .font(.jakarta(.semibold, size: 16, relativeTo: .body))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .background(style == .apple ? AnyShapeStyle(.black) : AnyShapeStyle(.white.opacity(0.08)), in: Capsule())
            .overlay {
                Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1)
            }
        }
        .buttonStyle(PressScaleButtonStyle(pressedScale: 0.97))
    }
}

/// A stand-in for the Google "G", drawn in Google's four colours.
/// Replace with the official logo asset before release.
private struct GoogleMark: View {
    var body: some View {
        Text(verbatim: "G")
            .font(.system(size: 18, weight: .bold, design: .rounded))
            .foregroundStyle(
                AngularGradient(
                    colors: [
                        Color(hex: 0x4285F4), Color(hex: 0x34A853), Color(hex: 0xFBBC05),
                        Color(hex: 0xEA4335), Color(hex: 0x4285F4)
                    ],
                    center: .center
                )
            )
            .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @State var viewModel: AccountViewModel = {
        let viewModel = AccountViewModel()
        viewModel.email = "amina.n@gmail.com"
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        CreateAccountView(viewModel: viewModel) {}
    }
    .preferredColorScheme(.dark)
}
