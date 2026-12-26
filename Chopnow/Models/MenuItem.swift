//
//  MenuItem.swift
//  Chopnow
//

import Foundation

/// A dish from a kitchen that Spice can suggest and the person can order.
struct MenuItem: Identifiable, Hashable, Codable {
    /// What a dish is like, used to match it to what someone asks for.
    enum Tag: String, Codable, CaseIterable {
        case spicy
        case vegetarian
        case chicken
        case beef
        case goat
        case rice
        case quick
        case local
        case grilled
        case breakfast
    }

    let id: String
    let name: String
    let kitchen: String
    /// Price of the food in Ugandan shillings, before delivery.
    let price: Int
    /// Usual time from order to door, in minutes.
    let minutes: Int
    let imageName: String
    /// A landscape photo for large cards. Falls back to `imageName`.
    var wideImageName: String?
    /// How well the dish fits the person's taste, 0...100.
    let matchPercent: Int
    /// Spice's reason for picking it, e.g. "You said spicy, under 20k".
    var reason: String?
    /// A few words of description for small cards, e.g. "Warm, slow-cooked".
    var note: String?
    /// The add-on Spice includes by default, e.g. "Extra pepper".
    var extra: String?
    var tags: Set<Tag> = []

    /// Flat delivery fee in shillings, until fees come from the server.
    static let deliveryFee = 2_000

    var total: Int { price + Self.deliveryFee }

    /// The dish with its add-on, e.g. "Pepper bean stew + extra pepper".
    var fullName: String {
        if let extra {
            "\(name) + \(extra.lowercased())"
        } else {
            name
        }
    }
}

extension MenuItem {
    // Sample menu until kitchens come from the server.
    static let pepperBeanStew = MenuItem(
        id: "pepper-bean-stew", name: "Pepper bean stew", kitchen: "Mama’s Kitchen",
        price: 15_000, minutes: 25, imageName: "DishBeanStew", wideImageName: "DishBeanStewWide",
        matchPercent: 94, reason: "Hearty, with real heat", note: "Hearty, with heat", extra: "Extra pepper",
        tags: [.spicy, .vegetarian, .local]
    )
    static let chickenLuwombo = MenuItem(
        id: "chicken-luwombo", name: "Chicken luwombo", kitchen: "Jajja’s Pot",
        price: 18_000, minutes: 35, imageName: "DishLuwombo",
        matchPercent: 88, reason: "Slow-cooked, like your favourites", note: "Warm, slow-cooked",
        tags: [.chicken, .local]
    )
    static let rolexSpecial = MenuItem(
        id: "rolex-special", name: "Rolex special", kitchen: "Wandegeya Rolex Stand",
        price: 6_000, minutes: 15, imageName: "DishRolex",
        matchPercent: 81, reason: "Quick and close by", note: "Quick, with a little heat",
        tags: [.quick, .breakfast, .vegetarian, .local]
    )
    static let beefPilau = MenuItem(
        id: "beef-pilau", name: "Beef pilau", kitchen: "Swahili Plate",
        price: 12_000, minutes: 30, imageName: "DishPilau",
        matchPercent: 86, reason: "Fragrant and filling", note: "Fragrant, filling",
        tags: [.beef, .rice]
    )
    static let goatMuchomo = MenuItem(
        id: "goat-muchomo", name: "Goat muchomo", kitchen: "Kabalagala Grill",
        price: 20_000, minutes: 40, imageName: "DishMuchomo",
        matchPercent: 79, reason: "Smoky, straight off the grill", note: "Smoky, char-grilled",
        tags: [.goat, .grilled, .local]
    )

    /// Everything that can be ordered, best match first.
    static let menu = [pepperBeanStew, chickenLuwombo, beefPilau, rolexSpecial, goatMuchomo]
    static let firstPicks = [pepperBeanStew, chickenLuwombo, rolexSpecial]
    static let moreIdeas = [chickenLuwombo, beefPilau]
}

extension Int {
    /// The amount in shillings as the designs show it, e.g. "UGX 17,000".
    var ugx: String {
        "UGX \(formatted(.number.grouping(.automatic).locale(Locale(identifier: "en_UG"))))"
    }
}
