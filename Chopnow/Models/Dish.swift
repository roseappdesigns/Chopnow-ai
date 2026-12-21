//
//  Dish.swift
//  Chopnow
//

import Foundation

/// A dish people can pick as a favourite while onboarding.
struct Dish: Identifiable, Hashable {
    let id: String
    let name: String
    /// Name of the photo in the asset catalog.
    let imageName: String
    /// Short flavour word Spice uses when it plays the taste back, e.g. "grilled".
    let tasteNote: String
    /// Lower values are mentioned first in Spice's taste summary.
    let tasteNoteRank: Int
}

extension Dish {
    static let rolex = Dish(id: "rolex", name: "Rolex", imageName: "DishRolex", tasteNote: "with a little heat", tasteNoteRank: 4)
    static let luwombo = Dish(id: "luwombo", name: "Luwombo", imageName: "DishLuwombo", tasteNote: "smoky", tasteNoteRank: 1)
    static let pilau = Dish(id: "pilau", name: "Pilau", imageName: "DishPilau", tasteNote: "fragrant", tasteNoteRank: 2)
    static let muchomo = Dish(id: "muchomo", name: "Muchomo", imageName: "DishMuchomo", tasteNote: "grilled", tasteNoteRank: 0)
    static let beanStew = Dish(id: "bean-stew", name: "Bean stew", imageName: "DishBeanStew", tasteNote: "hearty", tasteNoteRank: 3)

    /// The favourites offered on the "What do you love?" question, in display order.
    static let onboardingPicks: [Dish] = [.rolex, .luwombo, .pilau, .muchomo, .beanStew]
}
