//
//  VerifyPhoneView.swift
//  Chopnow
//

import SwiftUI

/// A2 · "Verify your phone". The number the person pays with on mobile money.
struct VerifyPhoneView: View {
    @Bindable var viewModel: AccountViewModel
    let onBack: () -> Void

    @State private var hasAppeared = false
    /// The text in the field. The view model cleans it up and this is set to the result,
    /// which is what makes the field show the tidied number.
    @State private var phoneInput = ""
    @FocusState private var isPhoneFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            AccountTopBar(stepNumber: 2, onBack: onBack)
                .padding(.horizontal, 16)

            VStack(spacing: 0) {
                AccountHeader(
                    title: "Verify your phone",
                    subtitle: Text("We’ll text a 6-digit code. Use the number you pay with on MoMo.")
                )
                .padding(.top, 20)
                .staggeredEntrance(isVisible: hasAppeared, index: 0)

                AccountFieldBox(label: "Phone number", isFocused: isPhoneFocused) {
                    HStack(spacing: 12) {
                        Text(verbatim: "🇺🇬")
                            .font(.system(size: 22))
                            .accessibilityHidden(true)

                        Text(verbatim: AccountViewModel.countryCode)
                            .font(.jakarta(.semibold, size: 17, relativeTo: .body))
                            .accessibilityLabel("Uganda, plus 2 5 6")

                        Rectangle()
                            .fill(.white.opacity(0.2))
                            .frame(width: 1, height: 24)

                        TextField("", text: $phoneInput, prompt: Text(verbatim: "772 123 456").foregroundStyle(Color.chopTextSecondary.opacity(0.6)))
                            .textContentType(.telephoneNumber)
                            .keyboardType(.numberPad)
                            .focused($isPhoneFocused)
                            .accessibilityLabel("Phone number")
                    }
                }
                .padding(.top, 22)
                .staggeredEntrance(isVisible: hasAppeared, index: 2)

                carrierNote
                    .padding(.top, 10)
                    .frame(maxWidth: .infinity, minHeight: 32, alignment: .topLeading)
            }
            .padding(.horizontal, 16)

            Spacer(minLength: 12)

            AccountNotice(text: viewModel.notice)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)

            PrimaryButton(title: viewModel.isWorking ? "Sending…" : "Send code") {
                Task {
                    await viewModel.sendCode()
                }
            }
            .disabled(!viewModel.isPhoneValid || viewModel.isWorking)
            .opacity(viewModel.isPhoneValid ? 1 : 0.5)
            .animation(.easeInOut(duration: 0.2), value: viewModel.isPhoneValid)
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .staggeredEntrance(isVisible: hasAppeared, index: 4)
        }
        .onAppear {
            phoneInput = viewModel.phoneText
            hasAppeared = true
            isPhoneFocused = true
        }
        .onChange(of: phoneInput) { _, typed in
            viewModel.phoneText = typed
            // Show the number as the view model understood it: digits only, grouped in threes.
            if viewModel.phoneText != typed {
                phoneInput = viewModel.phoneText
            }
        }
        .sensoryFeedback(.success, trigger: viewModel.carrier)
    }

    /// Names the network as soon as the first digits give it away.
    @ViewBuilder
    private var carrierNote: some View {
        ZStack(alignment: .leading) {
            if let carrier = viewModel.carrier {
                SuccessChip(text: carrier.readyNote)
                    .id(carrier)
                    .transition(.scale(scale: 0.8, anchor: .leading).combined(with: .opacity))
            } else if viewModel.isPhoneUnsupported {
                Text("Use an MTN or Airtel number, so you can pay with mobile money.")
                    .font(.jakarta(.medium, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopBrandText)
                    .transition(.opacity)
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.3), value: viewModel.carrier)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isPhoneUnsupported)
    }
}

#Preview {
    @Previewable @State var viewModel: AccountViewModel = {
        let viewModel = AccountViewModel()
        viewModel.email = "amina.n@gmail.com"
        viewModel.submitEmail()
        viewModel.phoneText = "772123456"
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        VerifyPhoneView(viewModel: viewModel) {}
    }
    .preferredColorScheme(.dark)
}
