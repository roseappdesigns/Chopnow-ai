//
//  BudgetRange.swift
//  Chopnow
//

import Foundation

/// What a person usually spends on one delivered meal, in Ugandan shillings.
enum BudgetRange: String, CaseIterable, Identifiable {
    case under10k
    case tenTo20k
    case twentyTo35k

    var id: String { rawValue }

    /// The range Spice starts the person on.
    static let suggested: BudgetRange = .tenTo20k

    var title: LocalizedStringResource {
        switch self {
        case .under10k: "Under 10k"
        case .tenTo20k: "10–20k"
        case .twentyTo35k: "20–35k"
        }
    }

    /// The kind of meal this range usually buys.
    var caption: LocalizedStringResource {
        switch self {
        case .under10k: "Quick bites"
        case .tenTo20k: "Most lunches"
        case .twentyTo35k: "Treat days"
        }
    }

    var imageName: String {
        switch self {
        case .under10k: "DishRolex"
        case .tenTo20k: "BudgetBeanStewPlate"
        case .twentyTo35k: "BudgetLuwomboPlate"
        }
    }

    /// Spice's comment shown under the cards while this range is in the middle, when it has
    /// nothing more personal to say.
    var spiceNote: LocalizedStringResource {
        switch self {
        case .under10k: "A rolex or a plate of katogo fits here. Good for quick bites between things."
        case .tenTo20k: "Most lunches around Kampala land here, so I started you at 10–20k."
        case .twentyTo35k: "Luwombo and full pilau plates sit here. I’ll save these for treat days."
        }
    }

    /// The line in the taste summary, e.g. "Usually 10–20k a meal".
    var summary: LocalizedStringResource {
        switch self {
        case .under10k: "Usually under 10k a meal"
        case .tenTo20k: "Usually 10–20k a meal"
        case .twentyTo35k: "Usually 20–35k a meal"
        }
    }
}
