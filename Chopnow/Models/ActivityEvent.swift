//
//  ActivityEvent.swift
//  Chopnow
//

import Foundation

/// Something that happened to an order, kept as the person's notifications.
struct ActivityEvent: Identifiable, Hashable, Codable {
    var id = UUID()
    let date: Date
    let orderID: Order.ID
    let status: Order.Status
    let title: String
    let detail: String

    var systemImage: String { status.systemImage }
}

extension ActivityEvent {
    /// The news that `order` has reached `status`.
    init(order: Order, status: Order.Status, date: Date) {
        let dish = order.item.name.lowercased()
        let title: String
        let detail: String

        switch status {
        case .confirmed:
            title = String(localized: "Order confirmed")
            detail = String(localized: "\(order.item.kitchen) has your order #\(String(order.id)).")
        case .cooking:
            title = String(localized: "Cooking now")
            detail = String(localized: "\(order.item.kitchen) is making your \(dish).")
        case .onTheWay:
            title = String(localized: "\(order.riderName) is on the way")
            detail = String(localized: "Your \(dish) has left the kitchen.")
        case .arriving:
            title = String(localized: "\(order.riderName) is almost there")
            detail = String(localized: "About 2 minutes away. Head to \(order.addressName).")
        case .delivered:
            title = String(localized: "Delivered")
            detail = String(localized: "Enjoy your \(dish). Tap to rate it.")
        }

        self.init(date: date, orderID: order.id, status: status, title: title, detail: detail)
    }
}

/// A line in the chat with a rider.
struct RiderMessage: Identifiable, Hashable {
    let id = UUID()
    let text: String
    let isMine: Bool
    let date: Date
}
