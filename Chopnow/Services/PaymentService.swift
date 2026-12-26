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

/// Order alerts: the iOS permission, and the notifications that tell the person how their
/// order is getting on while Chopnow is not on screen.
nonisolated enum OrderAlerts {
    /// What iOS has been told about alerts.
    enum Permission: Sendable {
        case notAsked
        case allowed
        case denied
    }

    static func permission() async -> Permission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: .notAsked
        case .denied: .denied
        default: .allowed
        }
    }

    /// True if the person has not yet answered the system permission alert.
    static func canAsk() async -> Bool {
        await permission() == .notAsked
    }

    /// Shows the system permission alert if the person has not answered it before.
    /// Returns true if alerts are allowed.
    @discardableResult
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// One alert to deliver `delay` seconds from now.
    struct Alert: Sendable {
        let identifier: String
        let title: String
        let body: String
        let delay: TimeInterval
    }

    /// Queues alerts with iOS. While Chopnow is open iOS keeps them quiet and the app
    /// shows its own banner instead.
    static func schedule(_ alerts: [Alert]) async {
        guard await permission() == .allowed else { return }
        let center = UNUserNotificationCenter.current()
        for alert in alerts where alert.delay >= 1 {
            let content = UNMutableNotificationContent()
            content.title = alert.title
            content.body = alert.body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: alert.delay, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: alert.identifier, content: content, trigger: trigger))
        }
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
