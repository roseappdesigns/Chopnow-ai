//
//  SpiceBrain.swift
//  Chopnow
//

import Foundation

/// Something Spice can offer to do, shown as a button under its reply.
enum SpiceAction: Hashable {
    case track(Order.ID)
    case help(Order.ID?)
    case browseMenu

    var title: LocalizedStringResource {
        switch self {
        case .track: "Track order"
        case .help: "Get help"
        case .browseMenu: "See the menu"
        }
    }
}

/// What Spice says back.
struct SpiceReply {
    var text: String
    /// Dishes to show under the reply, best first.
    var items: [MenuItem] = []
    var actions: [SpiceAction] = []
    /// Set when the person has said yes to a dish and it should be ordered now.
    var confirmedItem: MenuItem?
}

/// Works out what to say to something the person typed or said.
protocol SpiceResponding {
    /// `lastOffer` is the dish Spice most recently suggested, so "yes" can mean something.
    func reply(to text: String, session: AppSession, lastOffer: MenuItem?) async -> SpiceReply
}

/// Spice's answers, worked out on the phone from the menu and the person's orders.
///
/// It understands dishes, kitchens, tastes, prices, speed, "my usual", yes and no, and
/// questions about a live order. It is a set of rules, not a language model, so it only
/// follows requests of those kinds.
struct LocalSpiceBrain: SpiceResponding {
    func reply(to text: String, session: AppSession, lastOffer: MenuItem?) async -> SpiceReply {
        let words = text.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        func has(_ phrases: String...) -> Bool {
            phrases.contains { words.contains($0) }
        }
        /// True if the message starts with one of `phrases` as a whole word.
        func starts(_ phrases: String...) -> Bool {
            phrases.contains { words == $0 || words.hasPrefix($0 + " ") || words.hasPrefix($0 + ",") || words.hasPrefix($0 + "!") || words.hasPrefix($0 + ".") }
        }

        guard !words.isEmpty else {
            return SpiceReply(text: String(localized: "I didn’t catch that. Tell me what you feel like eating."))
        }

        // Yes or no to the dish on the table.
        // Only short answers count, so "ok, something cheaper" is not taken as a yes.
        let isShort = words.split(separator: " ").count <= 4
            && !has("something", "else", "other", "cheaper", "instead", "find", "want", "show")
        if let lastOffer, isShort, starts("yes", "yeah", "yep", "ok", "okay", "sure", "please", "go ahead", "do it", "send it", "order it", "order that", "confirm") {
            return SpiceReply(text: String(localized: "On it. Sending your \(lastOffer.name.lowercased()) order now."), confirmedItem: lastOffer)
        }
        if words == "no" || starts("no thanks", "no thank you", "nope", "cancel", "not that", "something else", "nah") {
            return SpiceReply(
                text: String(localized: "No problem. What do you feel like instead? You can say a dish, a taste or a budget."),
                actions: [.browseMenu]
            )
        }

        // A live order.
        if has("where", "track", "status", "rider", "how long", "my order", "arrive", "arriving", "eta", "brian") {
            if let order = session.activeOrder {
                let stage: String = switch order.status {
                case .confirmed: String(localized: "confirmed and about to be cooked")
                case .cooking: String(localized: "being cooked at \(order.item.kitchen)")
                case .onTheWay: String(localized: "on the way with \(order.riderName), about \(order.minutesLeft) min out")
                case .arriving: String(localized: "almost at your gate with \(order.riderName)")
                case .delivered: String(localized: "delivered")
                }
                return SpiceReply(
                    text: String(localized: "Your \(order.item.name.lowercased()) is \(stage). It should arrive about \(order.expectedAt.shortClock)."),
                    actions: [.track(order.id)]
                )
            }
            if let last = session.pastOrders.first {
                return SpiceReply(
                    text: String(localized: "Nothing is on the way right now. Your last order, \(last.item.name.lowercased()), was delivered at \((last.deliveredAt ?? last.placedAt).shortClock)."),
                    actions: [.help(last.id)]
                )
            }
            return SpiceReply(text: String(localized: "You haven’t ordered anything yet. Tell me what you feel like and I’ll find it."), items: Array(MenuItem.firstPicks.prefix(2)))
        }

        // Something went wrong.
        if has("help", "refund", "problem", "wrong", "cold", "missing", "complain", "late", "charged") {
            let order = session.orders.first
            return SpiceReply(
                text: order == nil
                    ? String(localized: "I can help. Open support and tell me what happened.")
                    : String(localized: "Sorry about that. Open help for order #\(String(order?.id ?? 0)) and I’ll sort it out."),
                actions: [.help(order?.id)]
            )
        }

        // The usual.
        if has("usual", "same again", "again", "same as last", "reorder", "last order") {
            if let usual = session.usualOrder {
                return SpiceReply(
                    text: String(localized: "Your usual: \(usual.title.lowercased()) from \(usual.item.kitchen), \(usual.item.total.ugx) delivered to \(session.placeName). Shall I order it?"),
                    items: [usual.item]
                )
            }
            return SpiceReply(
                text: String(localized: "You don’t have a usual yet. Here’s what I’d start you with."),
                items: Array(MenuItem.firstPicks.prefix(3))
            )
        }

        // Saved dishes.
        if has("saved", "favourite", "favorite", "liked") {
            let saved = session.savedItems
            if saved.isEmpty {
                return SpiceReply(text: String(localized: "You haven’t saved any dishes yet. Tap the heart on a dish to keep it."), actions: [.browseMenu])
            }
            return SpiceReply(text: String(localized: "Here are the dishes you’ve saved."), items: Array(saved.prefix(3)))
        }

        // Greetings and thanks.
        if starts("hi", "hello", "hey", "good morning", "good afternoon", "good evening") && words.count < 24 {
            return SpiceReply(text: String(localized: "Hi \(session.firstName)! What do you feel like eating? You can say things like “something spicy under 15k”."))
        }
        if has("thank") {
            return SpiceReply(text: String(localized: "Any time, \(session.firstName)."))
        }

        return dishes(for: words, session: session)
    }

    // MARK: - Finding dishes

    /// Words people use for each kind of dish.
    private static let tagWords: [(MenuItem.Tag, [String])] = [
        (.spicy, ["spicy", "spice", "pepper", "hot food", "heat", "chilli", "chili"]),
        (.vegetarian, ["vegetarian", "veggie", "veg ", "no meat", "meatless", "beans", "bean"]),
        (.chicken, ["chicken"]),
        (.beef, ["beef"]),
        (.goat, ["goat", "meat"]),
        (.rice, ["rice", "pilau"]),
        (.grilled, ["grill", "roast", "muchomo", "bbq", "barbecue"]),
        (.breakfast, ["breakfast", "snack", "light", "small"]),
        (.local, ["local", "traditional", "ugandan", "luwombo", "matooke"])
    ]

    private func dishes(for words: String, session: AppSession) -> SpiceReply {
        func has(_ phrases: String...) -> Bool {
            phrases.contains { words.contains($0) }
        }

        var matches = MenuItem.menu
        var reasons: [String] = []

        // A dish or kitchen named outright wins over everything else.
        let named = MenuItem.menu.filter { item in
            let nameWords = item.name.lowercased().split(separator: " ").map(String.init).filter { $0.count > 3 && $0 != "special" }
            return nameWords.contains { words.contains($0) } || words.contains(item.kitchen.lowercased().replacingOccurrences(of: "’", with: "'"))
        }
        if !named.isEmpty {
            matches = named
        } else {
            let wanted = Self.tagWords.filter { _, phrases in phrases.contains { words.contains($0) } }.map(\.0)
            for tag in wanted {
                let tagged = matches.filter { $0.tags.contains(tag) }
                if !tagged.isEmpty {
                    matches = tagged
                    reasons.append(tag.rawValue)
                }
            }
        }

        // A price limit.
        var limit = Self.priceLimit(in: words)
        if limit == nil, has("cheap", "budget", "broke", "affordable", "low price") {
            limit = 12_000
        }
        var missedBudget = false
        if let limit {
            let affordable = matches.filter { $0.price <= limit }
            if affordable.isEmpty {
                missedBudget = true
                matches.sort { $0.price < $1.price }
            } else {
                matches = affordable
                reasons.append(String(localized: "under \(limit.ugx)"))
            }
        }

        // Speed.
        let wantsFast = has("quick", "fast", "hurry", "soon", "asap", "starving", "now")
        if wantsFast {
            matches.sort { $0.minutes < $1.minutes }
            reasons.append(String(localized: "fastest first"))
        } else if has("cheapest", "lowest") {
            matches.sort { $0.price < $1.price }
        }

        let shown = Array(matches.prefix(3))
        guard let top = shown.first else {
            return SpiceReply(text: String(localized: "I couldn’t find that near \(session.areaName). Here’s the menu instead."), actions: [.browseMenu])
        }

        let lead = "\(top.name) from \(top.kitchen), \(top.price.ugx), about \(top.minutes) min"
        let text: String
        if missedBudget, let limit {
            text = String(localized: "Nothing fits under \(limit.ugx) right now. The closest is \(lead).")
        } else if !named.isEmpty && shown.count == 1 {
            text = String(localized: "\(lead). Shall I order it to \(session.placeName)?")
        } else if reasons.isEmpty && named.isEmpty {
            text = String(localized: "I’m not sure what you’re after, so here’s what I’d pick for you: \(lead). Try a dish, a taste, a budget or “my usual”.")
        } else if shown.count == 1 {
            text = String(localized: "One dish fits: \(lead). Shall I order it?")
        } else {
            text = String(localized: "My pick is \(lead). Here are \(shown.count) that fit. Say yes and I’ll order the first one.")
        }
        return SpiceReply(text: text, items: shown)
    }

    /// A price limit in shillings from phrases like "under 10k", "below 15,000" or "max 8000".
    private static func priceLimit(in words: String) -> Int? {
        guard let match = words.firstMatch(of: #/(\d{1,3})(?:[,.]?(\d{3}))?\s*(k\b)?/#) else { return nil }
        guard let lead = Int(match.1) else { return nil }

        if let thousands = match.2, let rest = Int(thousands) {
            return lead * 1_000 + rest
        }
        if match.3 != nil {
            return lead * 1_000
        }
        // A bare small number only counts as a price next to a word about price.
        let mentionsPrice = ["under", "below", "less", "max", "budget", "ugx", "shilling", "spend"].contains { words.contains($0) }
        guard mentionsPrice else { return nil }
        return lead < 100 ? lead * 1_000 : lead
    }
}
