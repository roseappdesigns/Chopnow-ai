//
//  PaymentMethod.swift
//  Chopnow
//

import Foundation

/// A way to pay for an order.
enum PaymentMethod: Hashable, Codable, Identifiable {
    /// A mobile money wallet. `digits` is the national number without the country code
    /// or leading zero, e.g. "772123456".
    case mobileMoney(digits: String)
    /// Cash handed to the rider at the door.
    case cash

    var id: String {
        switch self {
        case .mobileMoney(let digits): digits
        case .cash: "cash"
        }
    }

    /// The network the wallet is on. Nil for cash.
    var carrier: MobileCarrier? {
        switch self {
        case .mobileMoney(let digits): MobileCarrier(nationalDigits: digits) ?? .mtn
        case .cash: nil
        }
    }

    var isCash: Bool { self == .cash }

    /// "MTN MoMo ··· 3456" or "Cash on delivery".
    var label: String {
        switch self {
        case .mobileMoney(let digits):
            "\((carrier ?? .mtn).walletName) ··· \(digits.suffix(4))"
        case .cash:
            String(localized: "Cash on delivery")
        }
    }

    /// A shorter name for tight spaces: "MoMo ··· 3456" or "Cash".
    var shortLabel: String {
        switch self {
        case .mobileMoney(let digits):
            "\(walletShortName) ··· \(digits.suffix(4))"
        case .cash:
            String(localized: "Cash")
        }
    }

    /// "MoMo" or "Airtel Money". Empty for cash.
    var walletShortName: String {
        switch carrier {
        case .mtn: "MoMo"
        case .airtel: "Airtel Money"
        case nil: ""
        }
    }

    /// "0772 ··· 3456". Empty for cash.
    var maskedPhone: String {
        switch self {
        case .mobileMoney(let digits): "0\(digits.prefix(3)) ··· \(digits.suffix(4))"
        case .cash: ""
        }
    }

    /// Turns what someone typed into a national number, or nil if it is not a mobile
    /// money number on a supported network.
    static func nationalDigits(from text: String) -> String? {
        var digits = text.filter(\.isWholeNumber)
        if digits.hasPrefix("256") {
            digits.removeFirst(3)
        }
        if digits.hasPrefix("0") {
            digits.removeFirst()
        }
        guard digits.count == 9, MobileCarrier(nationalDigits: digits) != nil else { return nil }
        return digits
    }
}
