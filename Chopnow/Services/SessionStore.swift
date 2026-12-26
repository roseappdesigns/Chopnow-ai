//
//  SessionStore.swift
//  Chopnow
//

import Foundation

/// Everything about the signed-in person that is kept between launches.
struct SessionSnapshot: Codable {
    var firstName: String
    var email: String
    var phoneDigits: String
    var addresses: [SavedAddress]
    var selectedAddressID: SavedAddress.ID?
    var paymentMethods: [PaymentMethod]
    var selectedPaymentID: PaymentMethod.ID
    var tasteTags: [String]
    var budgetTitle: String?
    var emailPreferences: EmailPreferences
    var savedItemIDs: [MenuItem.ID]
    var orders: [Order]
    var activity: [ActivityEvent]
    var activitySeenAt: Date
}

/// Keeps the session on this device.
///
/// There is no server yet, so this is the only copy of the person's account and orders.
struct SessionStore {
    private static let key = "chopnow.session.v1"

    func load() -> SessionSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: Self.key) else { return nil }
        return try? JSONDecoder().decode(SessionSnapshot.self, from: data)
    }

    func save(_ snapshot: SessionSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
    }

    func clear() {
        UserDefaults.standard.removeObject(forKey: Self.key)
    }
}
