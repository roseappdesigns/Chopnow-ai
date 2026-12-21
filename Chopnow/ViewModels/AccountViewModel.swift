//
//  AccountViewModel.swift
//  Chopnow
//

import Foundation
import Observation

/// Drives account creation: email, phone verification, name and email updates.
@Observable
final class AccountViewModel {
    enum Step: Int, Hashable {
        case email
        case phone
        case code
        case profile
        case ready
    }

    /// A way of signing in that is drawn in the designs but not connected yet.
    enum Provider {
        case apple
        case google
        case existingAccount
    }

    private(set) var step: Step = .email
    /// True when the last move was backwards, so screens can slide the right way.
    private(set) var isMovingBack = false

    var email = ""
    /// The national number without country code or leading zero, digits only, e.g. "772123456".
    private(set) var phoneDigits = ""
    /// The verification code typed so far, digits only.
    private(set) var code = ""
    var firstName = ""
    var preferences = EmailPreferences()

    /// True while waiting for the server.
    private(set) var isWorking = false
    /// A short message under the buttons, e.g. when something is not available yet.
    private(set) var notice: String?
    /// Counts refused codes; each change shakes the code boxes.
    private(set) var wrongCodeCount = 0
    /// Seconds until another code can be requested.
    private(set) var resendSecondsLeft = 0
    private(set) var lastChannel: CodeChannel = .sms

    static let countryCode = "+256"
    static let phoneLength = 9
    static let codeLength = 6
    private static let resendDelay = 45

    private let service: any AccountServicing
    private var resendTimer: Task<Void, Never>?

    init(service: any AccountServicing = DemoAccountService()) {
        self.service = service
    }

    // MARK: - Email

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A light check that the text looks like an email address. The server has the final say.
    var isEmailValid: Bool {
        trimmedEmail.wholeMatch(of: /[^@\s]+@[^@\s]+\.[^@\s]{2,}/) != nil
    }

    func submitEmail() {
        guard isEmailValid else { return }
        email = trimmedEmail
        move(to: .phone)
    }

    /// Apple, Google and signing in to an existing account need the server, which is not built yet.
    func choose(_ provider: Provider) {
        notice = switch provider {
        case .apple: String(localized: "Sign in with Apple isn’t connected yet. Use your email for now.")
        case .google: String(localized: "Google sign-in isn’t connected yet. Use your email for now.")
        case .existingAccount: String(localized: "Signing in to an existing account isn’t available yet.")
        }
    }

    /// Hides the current message, e.g. once the person starts typing again.
    func clearNotice() {
        notice = nil
    }

    // MARK: - Phone

    /// The number as typed, grouped in threes: "772 123 456".
    var phoneText: String {
        get { Self.grouped(phoneDigits) }
        set {
            var digits = newValue.filter(\.isWholeNumber)
            // Accept numbers pasted with the country code or typed with a leading zero.
            if digits.hasPrefix("256"), digits.count > Self.phoneLength {
                digits.removeFirst(3)
            }
            while digits.hasPrefix("0") {
                digits.removeFirst()
            }
            phoneDigits = String(digits.prefix(Self.phoneLength))
        }
    }

    var carrier: MobileCarrier? {
        phoneDigits.count >= 2 ? MobileCarrier(nationalDigits: phoneDigits) : nil
    }

    var isPhoneValid: Bool {
        phoneDigits.count == Self.phoneLength && carrier != nil
    }

    /// True when a full number has been typed that is not on a network Chopnow can charge.
    var isPhoneUnsupported: Bool {
        phoneDigits.count == Self.phoneLength && carrier == nil
    }

    /// "+256 772 123 456"
    var displayPhone: String {
        "\(Self.countryCode) \(Self.grouped(phoneDigits))"
    }

    /// The number with its digits hidden, for the code screen: "+256 **********"
    var maskedPhone: String {
        "\(Self.countryCode) \(String(repeating: "*", count: Self.phoneLength + 1))"
    }

    private var internationalPhone: String {
        Self.countryCode + phoneDigits
    }

    private static func grouped(_ digits: String) -> String {
        var groups: [Substring] = []
        var rest = Substring(digits)
        while !rest.isEmpty {
            groups.append(rest.prefix(3))
            rest = rest.dropFirst(3)
        }
        return groups.joined(separator: " ")
    }

    func sendCode() async {
        guard isPhoneValid, !isWorking else { return }
        if await requestCode(via: .sms) {
            code = ""
            move(to: .code)
        }
    }

    // MARK: - Code

    var codeText: String {
        get { code }
        set {
            code = String(newValue.filter(\.isWholeNumber).prefix(Self.codeLength))
        }
    }

    var isCodeComplete: Bool {
        code.count == Self.codeLength
    }

    /// "0:42"
    var resendCountdown: String {
        Duration.seconds(resendSecondsLeft).formatted(.time(pattern: .minuteSecond))
    }

    /// Checks the code once all six digits are in.
    func verifyCode() async {
        guard isCodeComplete, !isWorking else { return }
        isWorking = true
        notice = nil
        defer { isWorking = false }

        do {
            try await service.verify(code: code, for: internationalPhone)
            resendTimer?.cancel()
            move(to: .profile)
        } catch AccountError.wrongCode {
            wrongCodeCount += 1
            code = ""
            notice = String(localized: "That code didn’t match. Try again.")
        } catch {
            notice = String(localized: "Couldn’t check the code. Check your connection and try again.")
        }
    }

    func resendCode(via channel: CodeChannel) async {
        guard !isWorking else { return }
        if await requestCode(via: channel) {
            code = ""
            notice = switch channel {
            case .sms: String(localized: "New code sent by SMS.")
            case .whatsApp: String(localized: "Code sent on WhatsApp.")
            }
        }
    }

    /// Asks for a code and restarts the resend countdown. Returns false if the request failed.
    private func requestCode(via channel: CodeChannel) async -> Bool {
        isWorking = true
        notice = nil
        defer { isWorking = false }

        do {
            try await service.sendCode(to: internationalPhone, via: channel)
        } catch {
            notice = String(localized: "Couldn’t send the code. Check your connection and try again.")
            return false
        }
        lastChannel = channel
        startResendCountdown()
        return true
    }

    private func startResendCountdown() {
        resendTimer?.cancel()
        resendSecondsLeft = Self.resendDelay
        resendTimer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, !Task.isCancelled else { return }
                if self.resendSecondsLeft > 0 {
                    self.resendSecondsLeft -= 1
                } else {
                    return
                }
            }
        }
    }

    // MARK: - Profile

    private var trimmedFirstName: String {
        firstName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canFinish: Bool {
        !trimmedFirstName.isEmpty
    }

    func finish() async {
        guard canFinish, !isWorking else { return }
        isWorking = true
        notice = nil
        defer { isWorking = false }

        do {
            firstName = trimmedFirstName
            try await service.createAccount(
                email: email,
                phone: internationalPhone,
                firstName: firstName,
                preferences: preferences
            )
            move(to: .ready)
        } catch {
            notice = String(localized: "Couldn’t create your account. Check your connection and try again.")
        }
    }

    // MARK: - Navigation

    /// Steps back one screen. Returns false on the first screen, where there is nothing to go back to.
    @discardableResult
    func goBack() -> Bool {
        switch step {
        case .email:
            return false
        case .phone:
            move(to: .email)
        case .code:
            resendTimer?.cancel()
            move(to: .phone)
        case .profile:
            // The phone is already verified; go back to it only to change the number.
            move(to: .phone)
        case .ready:
            return false
        }
        return true
    }

    private func move(to newStep: Step) {
        isMovingBack = newStep.rawValue < step.rawValue
        notice = nil
        step = newStep
    }
}
