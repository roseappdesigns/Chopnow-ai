//
//  DishSuggestion.swift
//  Chopnow
//

import Foundation

/// One of Spice's picks: a dish, its full delivered price and the reason it was chosen.
struct DishSuggestion: Identifiable, Hashable {
    let id: String
    let title: String
    let imageName: String
    /// Delivered price in Ugandan shillings.
    let deliveredPrice: Int
    let reason: String
    let isBestMatch: Bool

    /// "UGX 16,000 delivered"
    var priceText: String {
        let amount = deliveredPrice.formatted(.number.locale(Locale(identifier: "en_UG")))
        return "UGX \(amount) delivered"
    }
}

extension DishSuggestion {
    /// The three sample picks shown on the "Three picks" intro page.
    static let introSamples: [DishSuggestion] = [
        DishSuggestion(
            id: "pepper-bean-stew",
            title: "Pepper bean stew",
            imageName: "DishBeanStew",
            deliveredPrice: 16_000,
            reason: "Spicy, under 20k, 12 min",
            isBestMatch: true
        ),
        DishSuggestion(
            id: "spicy-veg-rolex",
            title: "Spicy veg rolex",
            imageName: "DishRolex",
            deliveredPrice: 9_000,
            reason: "Cheapest spicy option",
            isBestMatch: false
        ),
        DishSuggestion(
            id: "pilau-with-beef",
            title: "Pilau with beef",
            imageName: "DishPilau",
            deliveredPrice: 17_000,
            reason: "Filling, 15 min away",
            isBestMatch: false
        )
    ]
}
