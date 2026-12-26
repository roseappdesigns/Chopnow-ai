//
//  AppSession.swift
//  Chopnow
//

import Foundation
import Observation

/// The signed-in person: who they are, where and how they pay, what they have saved and
/// ordered, and how their live orders are getting on.
@Observable
final class AppSession {
    // MARK: - Person

    private(set) var firstName: String
    private(set) var email: String
    /// The number the account was verified with, without country code or leading zero.
    let phoneDigits: String
    /// What Spice has learned the person likes, e.g. ["Rolex", "Luwombo"].
    private(set) var tasteTags: [String]
    /// The usual spend per meal, e.g. "10–20k". Nil if the question was skipped.
    private(set) var budgetTitle: String?
    private(set) var emailPreferences: EmailPreferences

    // MARK: - Addresses and payment

    private(set) var addresses: [SavedAddress]
    private(set) var selectedAddressID: SavedAddress.ID?
    private(set) var paymentMethods: [PaymentMethod]
    private(set) var selectedPaymentID: PaymentMethod.ID

    // MARK: - Saved, orders and activity

    private(set) var savedItemIDs: [MenuItem.ID] = []
    /// Newest first.
    private(set) var orders: [Order] = []
    /// Order news, newest first.
    private(set) var activity: [ActivityEvent] = []
    private var activitySeenAt = Date.distantPast
    /// The latest order news, shown as a banner over whatever is on screen.
    var banner: ActivityEvent?
    /// Chats with riders, by order. Not kept between launches.
    private(set) var riderMessages: [Order.ID: [RiderMessage]] = [:]

    private let store: SessionStore?
    private var ticker: Task<Void, Never>?

    // MARK: - Setup

    /// A new account, straight from onboarding and sign-up.
    init(
        firstName: String,
        email: String,
        phoneDigits: String,
        address: SavedAddress?,
        tasteTags: [String],
        budgetTitle: String?,
        emailPreferences: EmailPreferences,
        store: SessionStore? = nil
    ) {
        self.firstName = firstName
        self.email = email
        self.phoneDigits = phoneDigits
        self.tasteTags = tasteTags
        self.budgetTitle = budgetTitle
        self.emailPreferences = emailPreferences
        self.addresses = address.map { [$0] } ?? []
        self.selectedAddressID = address?.id
        let wallet = PaymentMethod.mobileMoney(digits: phoneDigits)
        self.paymentMethods = [wallet, .cash]
        self.selectedPaymentID = wallet.id
        self.store = store
        save()
    }

    /// The account saved on this device, or nil if no one is signed in.
    init?(restoringFrom store: SessionStore) {
        guard let snapshot = store.load() else { return nil }
        firstName = snapshot.firstName
        email = snapshot.email
        phoneDigits = snapshot.phoneDigits
        tasteTags = snapshot.tasteTags
        budgetTitle = snapshot.budgetTitle
        emailPreferences = snapshot.emailPreferences
        addresses = snapshot.addresses
        selectedAddressID = snapshot.selectedAddressID
        paymentMethods = snapshot.paymentMethods
        selectedPaymentID = snapshot.selectedPaymentID
        savedItemIDs = snapshot.savedItemIDs
        orders = snapshot.orders
        activity = snapshot.activity
        activitySeenAt = snapshot.activitySeenAt
        self.store = store
        // Catch up on anything that happened while the app was closed.
        startTicking()
    }

    private func save() {
        store?.save(
            SessionSnapshot(
                firstName: firstName, email: email, phoneDigits: phoneDigits,
                addresses: addresses, selectedAddressID: selectedAddressID,
                paymentMethods: paymentMethods, selectedPaymentID: selectedPaymentID,
                tasteTags: tasteTags, budgetTitle: budgetTitle, emailPreferences: emailPreferences,
                savedItemIDs: savedItemIDs, orders: orders, activity: activity, activitySeenAt: activitySeenAt
            )
        )
    }

    /// Ends the session and forgets the account on this device.
    func signOut() {
        ticker?.cancel()
        ticker = nil
        OrderAlerts.cancelAll()
        store?.clear()
    }

    // MARK: - Profile

    func updateProfile(firstName: String, email: String) {
        self.firstName = firstName
        self.email = email
        save()
    }

    func update(_ preferences: EmailPreferences) {
        emailPreferences = preferences
        save()
    }

    // MARK: - Addresses

    var address: SavedAddress? {
        addresses.first { $0.id == selectedAddressID } ?? addresses.first
    }

    /// Where orders go, e.g. "Mulago Hospital · main gate".
    var placeName: String {
        address?.name ?? String(localized: "Add a delivery address")
    }

    /// The neighbourhood, e.g. "Mulago".
    var areaName: String {
        address?.area ?? address?.name ?? String(localized: "Kampala")
    }

    /// Adds an address and delivers there from now on.
    func add(_ newAddress: SavedAddress) {
        if let existing = addresses.first(where: { $0.name == newAddress.name }) {
            selectedAddressID = existing.id
        } else {
            addresses.append(newAddress)
            selectedAddressID = newAddress.id
        }
        save()
    }

    func selectAddress(_ id: SavedAddress.ID) {
        selectedAddressID = id
        save()
    }

    func removeAddress(_ id: SavedAddress.ID) {
        addresses.removeAll { $0.id == id }
        if selectedAddressID == id {
            selectedAddressID = addresses.first?.id
        }
        save()
    }

    // MARK: - Payment

    var payment: PaymentMethod {
        paymentMethods.first { $0.id == selectedPaymentID } ?? paymentMethods.first ?? .cash
    }

    /// Adds a mobile money number and pays with it from now on.
    func addMobileMoney(digits: String) {
        let method = PaymentMethod.mobileMoney(digits: digits)
        if !paymentMethods.contains(method) {
            // Keep cash last.
            paymentMethods.insert(method, at: max(paymentMethods.count - 1, 0))
        }
        selectedPaymentID = method.id
        save()
    }

    func selectPayment(_ id: PaymentMethod.ID) {
        selectedPaymentID = id
        save()
    }

    func removePayment(_ id: PaymentMethod.ID) {
        guard id != PaymentMethod.cash.id else { return }
        paymentMethods.removeAll { $0.id == id }
        if selectedPaymentID == id {
            selectedPaymentID = paymentMethods.first?.id ?? PaymentMethod.cash.id
        }
        save()
    }

    // MARK: - Saved dishes

    var savedItems: [MenuItem] {
        savedItemIDs.compactMap { id in MenuItem.menu.first { $0.id == id } }
    }

    func isSaved(_ item: MenuItem) -> Bool {
        savedItemIDs.contains(item.id)
    }

    func toggleSaved(_ item: MenuItem) {
        if let index = savedItemIDs.firstIndex(of: item.id) {
            savedItemIDs.remove(at: index)
        } else {
            savedItemIDs.insert(item.id, at: 0)
        }
        save()
    }

    // MARK: - Orders

    var activeOrder: Order? {
        orders.first(where: \.isActive)
    }

    var activeOrders: [Order] {
        orders.filter(\.isActive)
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

    /// Records an order and starts its delivery.
    @discardableResult
    func placeOrder(for item: MenuItem) -> Order {
        let now = Date.now
        let method = payment
        let order = Order(
            id: (orders.map(\.id).max() ?? 2480) + 1,
            item: item,
            total: item.total,
            placedAt: now,
            expectedAt: now.addingTimeInterval(Double(item.minutes) * 60),
            riderName: "Brian",
            addressName: placeName,
            paymentLabel: method.label,
            isPaid: !method.isCash
        )
        orders.insert(order, at: 0)
        activity.insert(ActivityEvent(order: order, status: .confirmed, date: now), at: 0)
        save()
        scheduleAlerts(for: order)
        startTicking()
        return order
    }

    func rate(_ id: Order.ID, stars: Int, notes: [String]) {
        guard let index = orders.firstIndex(where: { $0.id == id }) else { return }
        orders[index].rating = stars
        orders[index].ratingNotes = notes
        save()
    }

    // MARK: - Live progress

    /// Moves live orders along while there are any.
    private func startTicking() {
        guard ticker == nil, orders.contains(where: \.isActive) else { return }
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.advanceOrders() else { break }
                try? await Task.sleep(for: .milliseconds(33))
            }
            self?.ticker = nil
        }
    }

    /// Brings every live order up to date with the clock. Returns false once none are live.
    private func advanceOrders() -> Bool {
        let now = Date.now
        var hasChangedStatus = false

        for index in orders.indices where orders[index].isActive {
            let order = orders[index]
            let (status, rideProgress) = order.progress(at: now)

            if status != order.status {
                // Report every stage passed, in order, in case several went by at once.
                for stage in Order.Status.allCases where stage > order.status && stage <= status {
                    let date = order.placedAt.addingTimeInterval(Order.seconds(until: stage))
                    let event = ActivityEvent(order: order, status: stage, date: date)
                    activity.insert(event, at: 0)
                    // Only announce news that is fresh.
                    if now.timeIntervalSince(date) < 5 {
                        banner = event
                    }
                }
                orders[index].status = status
                if status == .delivered {
                    orders[index].deliveredAt = order.placedAt.addingTimeInterval(Order.seconds(until: .delivered))
                }
                hasChangedStatus = true
            }
            if orders[index].rideProgress != rideProgress {
                orders[index].rideProgress = rideProgress
            }
        }

        if hasChangedStatus {
            save()
        }
        return orders.contains(where: \.isActive)
    }

    /// Queues an iOS alert for each stage still to come, for when Chopnow is in the background.
    private func scheduleAlerts(for order: Order) {
        let alerts = Order.Status.allCases.filter { $0 > .confirmed }.map { status in
            let event = ActivityEvent(order: order, status: status, date: .now)
            return OrderAlerts.Alert(
                identifier: "order-\(order.id)-\(status.rawValue)",
                title: event.title,
                body: event.detail,
                delay: Order.seconds(until: status)
            )
        }
        Task {
            await OrderAlerts.schedule(alerts)
        }
    }

    // MARK: - Activity

    var hasUnreadActivity: Bool {
        activity.first.map { $0.date > activitySeenAt } ?? false
    }

    func markActivitySeen() {
        activitySeenAt = .now
        save()
    }

    // MARK: - Rider chat

    /// Sends a message to the rider. There are no real riders yet, so the reply is a
    /// stand-in that fits where the order has got to.
    func sendToRider(_ text: String, orderID: Order.ID) {
        riderMessages[orderID, default: []].append(RiderMessage(text: text, isMine: true, date: .now))
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.6))
            guard let self, let order = self.order(withID: orderID) else { return }
            // Don't say the same thing twice in a row.
            let isFollowUp = (self.riderMessages[orderID] ?? []).contains { !$0.isMine }
            let reply: String = switch (order.status, isFollowUp) {
            case (.confirmed, false), (.cooking, false): String(localized: "Got it. I’m at the kitchen waiting for your food.")
            case (.confirmed, true), (.cooking, true): String(localized: "Noted. I’ll set off as soon as it’s packed.")
            case (.onTheWay, false): String(localized: "Okay! I’m on the road now, see you in a few minutes.")
            case (.onTheWay, true): String(localized: "Sure, no problem. About \(order.minutesLeft) min.")
            case (.arriving, false): String(localized: "Almost there. I’m coming to \(order.addressName).")
            case (.arriving, true): String(localized: "Okay, I can see the place now.")
            case (.delivered, _): String(localized: "Thanks! Enjoy your meal.")
            }
            self.riderMessages[orderID, default: []].append(RiderMessage(text: reply, isMine: false, date: .now))
        }
    }
}

// MARK: - Previews

extension AppSession {
    /// The person from the designs, for previews. Nothing is saved.
    static func sample(withPastOrder: Bool = false) -> AppSession {
        let session = AppSession(
            firstName: "Amina",
            email: "amina.n@gmail.com",
            phoneDigits: "772123456",
            address: .sample,
            tasteTags: ["Spicy", "Beans", "Local food"],
            budgetTitle: "10–20k",
            emailPreferences: EmailPreferences()
        )
        if withPastOrder {
            let placed = Date.now.addingTimeInterval(-3 * 24 * 3600)
            session.orders = [
                .sample(placedAt: placed, status: .delivered, rideProgress: 1, deliveredAt: placed.addingTimeInterval(1440))
            ]
        }
        return session
    }

    /// A person whose order is part-way to them, for previews. The order does not move.
    static func sampleOnTheWay(progress: Double = 0.45) -> AppSession {
        let session = sample()
        session.orders = [
            .sample(placedAt: Date.now.addingTimeInterval(-19 * 60), status: .onTheWay, rideProgress: progress)
        ]
        return session
    }
}

extension Order {
    static func sample(placedAt: Date, status: Status, rideProgress: Double = 0, deliveredAt: Date? = nil) -> Order {
        Order(
            id: 2481, item: .pepperBeanStew, total: MenuItem.pepperBeanStew.total,
            placedAt: placedAt, expectedAt: placedAt.addingTimeInterval(1500), riderName: "Brian",
            addressName: SavedAddress.sample.name, paymentLabel: PaymentMethod.mobileMoney(digits: "772123456").label,
            isPaid: true, status: status, rideProgress: rideProgress, deliveredAt: deliveredAt
        )
    }
}
