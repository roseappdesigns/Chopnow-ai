//
//  PaymentService.swift
//  Chopnow
//

import Foundation
import UserNotifications

/// Collects mobile money payments.
protocol PaymentServicing {
    /// Sends a mobile money prompt to `phone` and returns once the person has approved it.
    /// Throws if the prompt is declined, times out or cannot be sent.
    func collect(amount: Int, from phone: String) async throws
}

/// A stand-in until Chopnow is connected to MTN and Airtel. It sends no prompt and takes
/// no money: every payment is "approved" after a few seconds.
struct DemoPaymentService: PaymentServicing {
    func collect(amount: Int, from phone: String) async throws {
        try await Task.sleep(for: .seconds(8))
    }
}

/// Asks iOS for permission to send order alerts.
enum OrderAlerts {
    /// True if the person has not yet answered the system permission alert.
    static func canAsk() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .notDetermined
    }

    /// Shows the system permission alert if the person has not answered it before.
    /// Returns true if alerts are allowed.
    @discardableResult
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
}
