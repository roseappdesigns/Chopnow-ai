//
//  EnterCodeView.swift
//  Chopnow
//

import SwiftUI

/// A3 · "Enter the code". Six boxes fed by one hidden text field, so the keyboard can
/// offer the code straight from Messages.
struct EnterCodeView: View {
    @Bindable var viewModel: AccountViewModel
    let onBack: () -> Void

    @State private var hasAppeared = false
    /// The text in the hidden field, kept in step with the view model's code.
    @State private var codeInput = ""
    @FocusState private var isCodeFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            AccountTopBar(stepNumber: 3, onBack: onBack)
                .padding(.horizontal, 16)

            VStack(alignment: .leading, spacing: 0) {
                AccountHeader(
                    title: "Enter the code",
                    subtitle: viewModel.lastChannel == .whatsApp
                        ? Text("Sent on WhatsApp to \(viewModel.displayPhone).")
                        : Text("Sent by SMS to \(viewModel.displayPhone).")
                )
                .padding(.top, 20)
                .staggeredEntrance(isVisible: hasAppeared, index: 0)

                Button("Change number", action: onBack)
                    .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopMandarinLight)
                    .padding(.top, 8)
                    .staggeredEntrance(isVisible: hasAppeared, index: 1)

                codeBoxes
                    .padding(.top, 22)
                    .staggeredEntrance(isVisible: hasAppeared, index: 2)

                resendRow
                    .padding(.top, 18)
                    .staggeredEntrance(isVisible: hasAppeared, index: 4)

                AccountNotice(text: viewModel.notice)
                    .padding(.top, 18)
            }
            .padding(.horizontal, 16)

            Spacer(minLength: 0)
        }
        .onAppear {
            codeInput = viewModel.code
            hasAppeared = true
            isCodeFocused = true
        }
        .onChange(of: codeInput) { _, typed in
            // Ignore typing while a code is being checked.
            if !viewModel.isWorking {
                viewModel.codeText = typed
            }
            if viewModel.code != typed {
                codeInput = viewModel.code
            }
        }
        .onChange(of: viewModel.code) { _, code in
            // The view model clears the code when it is refused or a new one is sent.
            if codeInput != code {
                codeInput = code
            }
        }
        .onChange(of: viewModel.wrongCodeCount) {
            isCodeFocused = true
        }
        .onChange(of: viewModel.isCodeComplete) { _, isComplete in
            if isComplete {
                Task {
                    await viewModel.verifyCode()
                }
            }
        }
        .sensoryFeedback(.error, trigger: viewModel.wrongCodeCount)
    }

    // MARK: - Code boxes

    private var codeBoxes: some View {
        let digits = Array(viewModel.code)

        return HStack(spacing: 8) {
            ForEach(0..<AccountViewModel.codeLength, id: \.self) { index in
                CodeBox(
                    digit: index < digits.count ? digits[index] : nil,
                    isCurrent: isCodeFocused && index == digits.count && !viewModel.isWorking
                )
            }
        }
        .opacity(viewModel.isWorking ? 0.6 : 1)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isWorking)
        // The real field sits invisibly on top: taps focus it, and typing fills the boxes.
        .overlay {
            TextField("", text: $codeInput)
                .textContentType(.oneTimeCode)
                .keyboardType(.numberPad)
                .focused($isCodeFocused)
                .foregroundStyle(.clear)
                .tint(.clear)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .accessibilityLabel("Verification code")
        }
        // A refused code shakes the boxes from side to side.
        .keyframeAnimator(initialValue: 0.0, trigger: viewModel.wrongCodeCount) { content, offset in
            content.offset(x: offset)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(-10, duration: 0.06)
                LinearKeyframe(10, duration: 0.1)
                LinearKeyframe(-7, duration: 0.1)
                LinearKeyframe(5, duration: 0.09)
                CubicKeyframe(0, duration: 0.12)
            }
        }
    }

    // MARK: - Resend

    private var resendRow: some View {
        HStack {
            if viewModel.resendSecondsLeft > 0 {
                Text("Resend in \(viewModel.resendCountdown)")
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.default, value: viewModel.resendSecondsLeft)
            } else {
                Button("Resend code") {
                    Task {
                        await viewModel.resendCode(via: .sms)
                    }
                }
                .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopMandarinLight)
            }

            Spacer()

            Button("Get it on WhatsApp") {
                Task {
                    await viewModel.resendCode(via: .whatsApp)
                }
            }
            .font(.jakarta(.semibold, size: 15, relativeTo: .subheadline))
            .foregroundStyle(Color.chopMandarinLight)
        }
        .disabled(viewModel.isWorking)
    }
}

/// One digit of the code. The box waiting for the next digit glows and shows a caret.
private struct CodeBox: View {
    let digit: Character?
    let isCurrent: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(.white.opacity(digit == nil ? 0.05 : 0.1))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        isCurrent ? Color.chopMandarinLight : .white.opacity(0.14),
                        lineWidth: isCurrent ? 1.5 : 1
                    )
            }
            .overlay {
                if let digit {
                    Text(String(digit))
                        .font(.jakarta(.semibold, size: 26, relativeTo: .title))
                        .foregroundStyle(Color.chopTextPrimary)
                        // Each digit pops in as it is typed.
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                } else if isCurrent {
                    Capsule()
                        .fill(Color.chopMandarinLight)
                        .frame(width: 2, height: 24)
                        .phaseAnimator([true, false]) { content, isVisible in
                            content.opacity(isVisible ? 1 : 0)
                        } animation: { _ in
                            .easeInOut(duration: 0.5)
                        }
                }
            }
            .shadow(color: .chopMandarin.opacity(isCurrent ? 0.3 : 0), radius: 10)
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .animation(.spring(duration: 0.3, bounce: 0.4), value: digit)
            .animation(.easeInOut(duration: 0.15), value: isCurrent)
            .accessibilityHidden(true)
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
        if viewModel.step == .code {
            EnterCodeView(viewModel: viewModel) {}
        }
    }
    .preferredColorScheme(.dark)
    .task {
        await viewModel.sendCode()
        viewModel.codeText = "481"
    }
}
