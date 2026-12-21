//
//  Order.swift
//  Chopnow
//

import Foundation

/// One order, from payment to the door.
struct Order: Identifiable, Hashable {
    enum Status: Int, Comparable, CaseIterable {
        case confirmed
        case cooking
        case onTheWay
        case delivered

        static func < (lhs: Status, rhs: Status) -> Bool {
            lhs.rawValue < rhs.rawValue
        }

        var title: LocalizedStringResource {
            switch self {
            case .confirmed: "Confirmed"
            case .cooking: "Cooking"
            case .onTheWay: "On the way"
            case .delivered: "Delivered"
            }
        }
    }

    /// The order number shown to the person, e.g. 2481.
    let id: Int
    let item: MenuItem
    let total: Int
    let placedAt: Date
    /// When the food should arrive.
    let expectedAt: Date
    let riderName: String
    var status: Status = .confirmed
    /// How far along the route the rider is, 0...1. Only meaningful while on the way.
    var rideProgress = 0.0
    var deliveredAt: Date?

    /// The dish with its add-on, e.g. "Pepper bean stew + extra pepper".
    var title: String {
        if let extra = item.extra {
            "\(item.name) + \(extra.lowercased())"
        } else {
            item.name
        }
    }

    var isActive: Bool { status != .delivered }
}

extension Date {
    /// A short clock time in the design's style, e.g. "1:25 pm".
    var shortClock: String {
        formatted(date: .omitted, time: .shortened).lowercased()
    }
}
