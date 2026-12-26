//
//  SpiceConversation.swift
//  Chopnow
//

import Foundation
import Observation

/// One turn in a conversation with Spice.
struct SpiceMessage: Identifiable {
    let id = UUID()
    let isFromSpice: Bool
    let text: String
    var items: [MenuItem] = []
    var actions: [SpiceAction] = []
}

/// A conversation with Spice, typed or spoken.
@Observable
final class SpiceConversation {
    private(set) var messages: [SpiceMessage] = []
    private(set) var isThinking = false
    /// The dish Spice last suggested, so "yes" orders it.
    private(set) var lastOffer: MenuItem?

    private let session: AppSession
    private let brain: any SpiceResponding

    init(session: AppSession, brain: any SpiceResponding = LocalSpiceBrain()) {
        self.session = session
        self.brain = brain
    }

    /// Things worth asking right now, offered as chips.
    var suggestions: [String] {
        var suggestions: [String] = []
        if session.activeOrder != nil {
            suggestions.append(String(localized: "Where’s my order?"))
        }
        if session.usualOrder != nil {
            suggestions.append(String(localized: "Order my usual"))
        }
        suggestions += [
            String(localized: "Something spicy"),
            String(localized: "Under 10k"),
            String(localized: "Fastest right now"),
            String(localized: "No meat")
        ]
        return suggestions
    }

    /// Opens the conversation with a line from Spice.
    func greet() {
        guard messages.isEmpty else { return }
        messages.append(
            SpiceMessage(
                isFromSpice: true,
                text: String(localized: "Hi \(session.firstName). Tell me what you feel like and I’ll find it near \(session.areaName).")
            )
        )
    }

    /// Adds what the person said and Spice's answer. Returns the answer.
    @discardableResult
    func send(_ text: String) async -> SpiceReply? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isThinking else { return nil }

        messages.append(SpiceMessage(isFromSpice: false, text: trimmed))
        isThinking = true
        // A beat, so the answer does not land before the question has settled.
        try? await Task.sleep(for: .seconds(0.7))
        let reply = await brain.reply(to: trimmed, session: session, lastOffer: lastOffer)
        isThinking = false

        messages.append(SpiceMessage(isFromSpice: true, text: reply.text, items: reply.items, actions: reply.actions))
        if reply.confirmedItem != nil {
            lastOffer = nil
        } else if let first = reply.items.first {
            lastOffer = first
        }
        return reply
    }
}
