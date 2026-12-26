//
//  Order.swift
//  Chopnow
//

import Foundation

/// One order, from payment to the door.
struct Order: Identifiable, Hashable, Codable {
    enum Status: Int, Comparable, CaseIterable, Codable {
        case confirmed
        case cooking
        case onTheWay
        case arriving
        case delivered

        static func < (lhs: Status, rhs: Status) -> Bool {
            lhs.rawValue < rhs.rawValue
        }

        var title: LocalizedStringResource {
            switch self {
            case .confirmed: "Confirmed"
            case .cooking: "Cooking"
            case .onTheWay: "On the way"
            case .arriving: "Arriving"
            case .delivered: "Delivered"
            }
        }

        var systemImage: String {
            switch self {
            case .confirmed: "checkmark.circle.fill"
            case .cooking: "flame.fill"
            case .onTheWay: "scooter"
            case .arriving: "mappin.and.ellipse"
            case .delivered: "bag.fill"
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
    /// Where it is going, e.g. "Mulago Hospital · main gate".
    let addressName: String
    /// How it is paid for, e.g. "MTN MoMo ··· 3456" or "Cash on delivery".
    let paymentLabel: String
    /// False for cash, which is paid to the rider at the door.
    let isPaid: Bool
    var status: Status = .confirmed
    /// How far along the route the rider is, 0...1. Only meaningful once the rider sets off.
    var rideProgress = 0.0
    var deliveredAt: Date?
    /// Stars the person gave the order, 1...5. Nil until they rate it.
    var rating: Int?
    /// What they said about it, e.g. ["Tasty", "Hot on arrival"].
    var ratingNotes: [String] = []

    /// The dish with its add-on, e.g. "Pepper bean stew + extra pepper".
    var title: String { item.fullName }

    var isActive: Bool { status != .delivered }
}

// MARK: - Sample delivery timeline

extension Order {
    // There are no real kitchens or riders yet, so every order follows the same short
    // timeline, measured from the moment it was placed. Working from the clock means an
    // order carries on correctly while the app is closed.
    static let confirmSeconds = 8.0
    static let cookingSeconds = 16.0
    static let rideSeconds = 60.0
    /// The rider counts as "arriving" for this last part of the ride.
    static let arrivingFraction = 0.7

    /// Seconds from placing an order until it reaches `status`.
    static func seconds(until status: Status) -> Double {
        switch status {
        case .confirmed: 0
        case .cooking: confirmSeconds
        case .onTheWay: confirmSeconds + cookingSeconds
        case .arriving: confirmSeconds + cookingSeconds + rideSeconds * arrivingFraction
        case .delivered: confirmSeconds + cookingSeconds + rideSeconds
        }
    }

    /// Where the order has got to at `date`.
    func progress(at date: Date) -> (status: Status, rideProgress: Double) {
        let elapsed = date.timeIntervalSince(placedAt)
        let rideStart = Self.seconds(until: .onTheWay)

        if elapsed < Self.seconds(until: .cooking) {
            return (.confirmed, 0)
        }
        if elapsed < rideStart {
            return (.cooking, 0)
        }
        let ride = min((elapsed - rideStart) / Self.rideSeconds, 1)
        if ride >= 1 {
            return (.delivered, 1)
        }
        return (ride >= Self.arrivingFraction ? .arriving : .onTheWay, ride)
    }

    /// Minutes until the rider arrives, for display.
    var minutesLeft: Int {
        switch status {
        case .onTheWay, .arriving:
            // The sample ride stands in for the last six minutes of a real one.
            max(Int((6 * (1 - rideProgress)).rounded(.up)), 1)
        case .delivered:
            0
        default:
            max(Int((expectedAt.timeIntervalSinceNow / 60).rounded(.up)), 1)
        }
    }
}

extension Date {
    /// A short clock time in the design's style, e.g. "1:25 pm".
    var shortClock: String {
        formatted(date: .omitted, time: .shortened).lowercased()
    }
}
