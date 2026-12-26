//
//  SavedAddress.swift
//  Chopnow
//

import Foundation
import CoreLocation

/// Somewhere the person has orders delivered.
struct SavedAddress: Identifiable, Hashable, Codable {
    var id = UUID()
    /// What riders are told, e.g. "Mulago Hospital · main gate".
    let name: String
    /// The neighbourhood, e.g. "Mulago". Nil when unknown.
    let area: String?
    /// The street or address line. Nil when unknown.
    let street: String?
    let latitude: Double
    let longitude: Double
}

extension SavedAddress {
    /// An address from a place found on the map and, optionally, the landmark to aim for.
    init(place: DeliveryPlace, landmark: DeliveryPlace.Landmark? = nil) {
        self.init(
            name: [place.shortName, landmark?.inlineName].compactMap { $0 }.joined(separator: " · "),
            area: place.area,
            street: place.street,
            latitude: place.coordinate.latitude,
            longitude: place.coordinate.longitude
        )
    }

    /// The address in the designs, for previews.
    static let sample = SavedAddress(
        name: "Mulago Hospital · main gate", area: "Mulago", street: "Upper Mulago Hill Rd",
        latitude: 0.33805, longitude: 32.57605
    )
}
