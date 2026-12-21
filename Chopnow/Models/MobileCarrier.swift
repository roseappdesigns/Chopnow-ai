//
//  MobileCarrier.swift
//  Chopnow
//

import Foundation

/// A Ugandan mobile network that offers mobile money.
enum MobileCarrier: String {
    case mtn
    case airtel

    /// The network a national number belongs to, judged by its first two digits.
    /// `digits` is the number without the country code or leading zero, e.g. "772123456".
    init?(nationalDigits digits: String) {
        switch digits.prefix(2) {
        case "77", "78", "76", "39": self = .mtn
        case "70", "74", "75", "20": self = .airtel
        default: return nil
        }
    }

    /// Shown under the phone field, e.g. "MTN Uganda · MoMo ready".
    var readyNote: LocalizedStringResource {
        switch self {
        case .mtn: "MTN Uganda · MoMo ready"
        case .airtel: "Airtel Uganda · Airtel Money ready"
        }
    }
}
