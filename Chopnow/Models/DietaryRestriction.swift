//
//  DietaryRestriction.swift
//  Chopnow
//

import Foundation

/// Things a person can ask Spice to leave out of every suggestion.
enum DietaryRestriction: String, CaseIterable, Identifiable {
    case noPork
    case noFish
    case noBeef
    case halal

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .noPork: "No pork"
        case .noFish: "No fish"
        case .noBeef: "No beef"
        case .halal: "Halal"
        }
    }
}
