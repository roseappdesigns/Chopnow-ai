//
//  AccountService.swift
//  Chopnow
//

import Foundation

/// How a verification code reaches the person.
enum CodeChannel {
    case sms
    case whatsApp
}

/// What the person has agreed to hear about by email.
struct EmailPreferences: Equatable, Codable {
    var ordersAndDelivery = true
    var weeklyPicks = false
    var kitchenOffers = false
}

enum AccountError: Error {
    /// The code typed does not match the one that was sent.
    case wrongCode
}

/// Creates accounts and verifies phone numbers.
protocol AccountServicing {
    /// Sends a 6-digit code to `phone`, an international number like "+256772123456".
    func sendCode(to phone: String, via channel: CodeChannel) async throws

    /// Checks the code the person typed. Throws `AccountError.wrongCode` if it does not match.
    func verify(code: String, for phone: String) async throws

    /// Saves the finished account.
    func createAccount(email: String, phone: String, firstName: String, preferences: EmailPreferences) async throws
}

/// A stand-in until the Chopnow server exists. It sends nothing and saves nothing:
/// every 6-digit code is accepted except "000000", which is refused so the error state
/// can be seen.
struct DemoAccountService: AccountServicing {
    func sendCode(to phone: String, via channel: CodeChannel) async throws {
        try await Task.sleep(for: .seconds(0.8))
    }

    func verify(code: String, for phone: String) async throws {
        try await Task.sleep(for: .seconds(0.7))
        if code == "000000" {
            throw AccountError.wrongCode
        }
    }

    func createAccount(email: String, phone: String, firstName: String, preferences: EmailPreferences) async throws {
        try await Task.sleep(for: .seconds(0.6))
    }
}
