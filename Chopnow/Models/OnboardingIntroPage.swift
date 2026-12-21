//
//  OnboardingIntroPage.swift
//  Chopnow
//

import Foundation

/// The three intro pages shown after the splash screen.
enum OnboardingIntroPage: Int, CaseIterable, Identifiable {
    case crave
    case picks
    case track

    var id: Int { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .crave: "Say what you crave"
        case .picks: "Three picks, each with a reason"
        case .track: "Pay with MoMo. Spice watches the road."
        }
    }

    var subtitle: LocalizedStringResource {
        switch self {
        case .crave: "Speak, type or tap a mood. Spice gets Kampala food talk, so “rolex with extra pili pili” just works."
        case .picks: "No endless scrolling. Spice shows why each dish fits you, with the full delivered price."
        case .track: "Track your rider by landmark, and get a heads-up before traffic slows them down."
        }
    }
}
