//
//  AppSession.swift
//  Chopnow
//

import Foundation
import Observation

/// The signed-in person and their orders, shared by every screen of the main app.
/// Everything lives in memory for now; nothing is saved between launches.
@Observable
final class AppSession {
    // MARK: - Person

    var firstName: String
    var email: String
    /// National number without country code or leading zero, e.g. "772123456".
    var phoneDigits: String
    /// Where orders go, e.g. "Mulago Hospital · main gate".
    var placeName: String
    /// The neighbourhood, e.g. "Mulago".
    var areaName: String
    /// What Spice has learned the person likes, e.g. ["Rolex", "Luwombo"].
    var tasteTags: [String]
    /// The usual spend per meal, e.g. "10–20k". Nil if the question was skipped.
    var budgetTitle: String?
    var emailPreferences: EmailPreferences

    // MARK: - Orders

    /// Newest first.
    private(set) var orders: [Order] = []
    private var deliveryTasks: [Order.ID: Task<Void, Never>] = [:]

    /// Seconds each stage of the sample delivery takes.
    private static let confirmSeconds = 4.0
    private static let cookingSeconds = 8.0
    private static let rideSeconds = 60.0

    init(
        firstName: String,
        email: String,
        phoneDigits: String,
        placeName: String,
        areaName: String,
        tasteTags: [String],
        budgetTitle: String?,
        emailPreferences: EmailPreferences
    ) {
        self.firstName = firstName
        self.email = email
        self.phoneDigits = phoneDigits
        self.placeName = placeName
        self.areaName = areaName
        self.tasteTags = tasteTags
        self.budgetTitle = budgetTitle
        self.emailPreferences = emailPreferences
    }

    // MARK: - Payment details

    var carrier: MobileCarrier {
        MobileCarrier(nationalDigits: phoneDigits) ?? .mtn
    }

    /// "MTN MoMo ··· 3456"
    var walletLabel: String {
        "\(carrier.walletName) ··· \(phoneDigits.suffix(4))"
    }

    /// A shorter wallet name for tight spaces: "MoMo ··· 3456"
    var shortWalletLabel: String {
        "\(carrier == .mtn ? "MoMo" : "Airtel") ··· \(phoneDigits.suffix(4))"
    }

    /// "0772 ··· 3456"
    var maskedPhone: String {
        "0\(phoneDigits.prefix(3)) ··· \(phoneDigits.suffix(4))"
    }

    // MARK: - Orders

    var activeOrder: Order? {
        orders.first(where: \.isActive)
    }

    var pastOrders: [Order] {
        orders.filter { !$0.isActive }
    }

    /// The most recent delivered order, offered as "your usual".
    var usualOrder: Order? {
        pastOrders.first
    }

    func order(withID id: Order.ID) -> Order? {
        orders.first { $0.id == id }
    }

    /// Records a paid order and starts its delivery.
    @discardableResult
    func placeOrder(for item: MenuItem) -> Order {
        let now = Date.now
        let order = Order(
            id: 2481 + orders.count,
            item: item,
            total: item.total,
            placedAt: now,
            expectedAt: now.addingTimeInterval(Double(item.minutes) * 60),
            riderName: "Brian"
        )
        orders.insert(order, at: 0)
        simulateDelivery(of: order.id)
        return order
    }

    /// Plays a sample delivery, since there are no real kitchens or riders yet:
    /// confirmed, cooking, then the rider travels the route and the order is delivered.
    private func simulateDelivery(of id: Order.ID) {
        deliveryTasks[id] = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(Self.confirmSeconds))
                self?.update(id) { $0.status = .cooking }
                try await Task.sleep(for: .seconds(Self.cookingSeconds))
                self?.update(id) { $0.status = .onTheWay }

                let start = Date.now
                while true {
                    try await Task.sleep(for: .milliseconds(33))
                    let progress = min(Date.now.timeIntervalSince(start) / Self.rideSeconds, 1)
                    self?.update(id) { $0.rideProgress = progress }
                    if progress >= 1 { break }
                }

                self?.update(id) {
                    $0.status = .delivered
                    $0.deliveredAt = .now
                }
            } catch {
                // The session ended; stop.
            }
        }
    }

    private func update(_ id: Order.ID, _ change: (inout Order) -> Void) {
        guard let index = orders.firstIndex(where: { $0.id == id }) else { return }
        change(&orders[index])
    }

    func signOut() {
        deliveryTasks.values.forEach { $0.cancel() }
        deliveryTasks = [:]
    }
}

extension AppSession {
    /// The person from the designs, for previews.
    static func sample(withPastOrder: Bool = false) -> AppSession {
        let session = AppSession(
            firstName: "Amina",
            email: "amina.n@gmail.com",
            phoneDigits: "772123456",
            placeName: "Mulago Hospital · main gate",
            areaName: "Mulago",
            tasteTags: ["Spicy", "Beans", "Local food"],
            budgetTitle: "10–20k",
            emailPreferences: EmailPreferences()
        )
        if withPastOrder {
            let placed = Date.now.addingTimeInterval(-3 * 24 * 3600)
            session.orders = [
                Order(
                    id: 2481, item: .pepperBeanStew, total: MenuItem.pepperBeanStew.total,
                    placedAt: placed, expectedAt: placed.addingTimeInterval(1500), riderName: "Brian",
                    status: .delivered, rideProgress: 1, deliveredAt: placed.addingTimeInterval(1440)
                )
            ]
        }
        return session
    }

    /// A person whose order is part-way to them, for previews. The order does not move.
    static func sampleOnTheWay(progress: Double = 0.45) -> AppSession {
        let session = sample()
        let placed = Date.now.addingTimeInterval(-19 * 60)
        session.orders = [
            Order(
                id: 2481, item: .pepperBeanStew, total: MenuItem.pepperBeanStew.total,
                placedAt: placed, expectedAt: placed.addingTimeInterval(1500), riderName: "Brian",
                status: .onTheWay, rideProgress: progress
            )
        ]
        return session
    }
}
