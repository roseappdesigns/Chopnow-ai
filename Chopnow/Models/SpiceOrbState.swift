//
//  SpiceOrbState.swift
//  Chopnow
//

import Foundation

/// What Spice, the AI assistant, is doing. Drives the motion of the spark orb.
enum SpiceOrbState: Hashable {
    /// Calm compact sphere with a slow rotation.
    case idle
    /// Sparks scatter outward and the halo brightens.
    case listening
    /// Sparks gather tight and swirl around a warm core.
    case thinking
    /// Sparks pulse outward in rings.
    case speaking
    /// Sparks settle into the Chopnow mark.
    case done

    var accessibilityDescription: LocalizedStringResource {
        switch self {
        case .idle: "Ready"
        case .listening: "Listening"
        case .thinking: "Thinking"
        case .speaking: "Speaking"
        case .done: "Done"
        }
    }
}
