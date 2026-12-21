//
//  DeliveryPlace.swift
//  Chopnow
//

import Foundation
import CoreLocation

/// Where an order should be delivered: a named place and the nearby spots riders know.
struct DeliveryPlace: Identifiable {
    /// A spot near the place that a rider can find without a map, like a gate or a fuel station.
    struct Landmark: Identifiable, Hashable {
        let name: String
        /// True for names that keep their capitals mid-sentence, like "Shell, Kira Rd".
        var isProperName = true

        var id: String { name }

        /// The name as it reads in the middle of a sentence, e.g. "main gate".
        var inlineName: String {
            isProperName ? name : name.lowercased()
        }
    }

    let id = UUID()
    /// The full name, e.g. "Mulago National Referral Hospital".
    let name: String
    /// A shorter name for tight spaces, e.g. "Mulago Hospital".
    let shortName: String
    /// The neighbourhood, e.g. "Mulago". Nil when unknown.
    let area: String?
    /// The street or address line, e.g. "Upper Mulago Hill Rd". Nil when unknown.
    let street: String?
    /// How precisely the place was located, in metres. Nil when the person typed it.
    let accuracy: Double?
    let coordinate: CLLocationCoordinate2D
    var landmarks: [Landmark]
}

extension DeliveryPlace {
    /// The place shown in the designs. Used for previews only.
    static let sample = DeliveryPlace(
        name: "Mulago National Referral Hospital",
        shortName: "Mulago Hospital",
        area: "Mulago",
        street: "Upper Mulago Hill Rd",
        accuracy: 20,
        coordinate: CLLocationCoordinate2D(latitude: 0.33805, longitude: 32.57605),
        landmarks: [
            Landmark(name: "Main gate", isProperName: false),
            Landmark(name: "Casualty", isProperName: false),
            Landmark(name: "Shell, Kira Rd")
        ]
    )
}
