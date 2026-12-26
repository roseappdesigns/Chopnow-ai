//
//  OrderSheets.swift
//  Chopnow
//

import SwiftUI

// MARK: - Receipt

/// A past order: what it was, where it went, what it cost, and what to do next.
struct ReceiptView: View {
    let session: AppSession
    let orderID: Order.ID
    /// Opens another part of the app.
    let open: (MainRoute) -> Void

    var body: some View {
        ChopSheet(title: "Receipt") {
            ScrollView {
                if let order = session.order(withID: orderID) {
                    VStack(spacing: 14) {
                        summary(order)
                        costs(order)

                        PrimaryButton(title: "Reorder · \(order.item.total.ugx)") {
                            open(.order(order.item, skipConfirm: false))
                        }
                        .padding(.top, 6)

                        HStack(spacing: 10) {
                            SecondaryButton(title: Text(order.rating == nil ? "Rate order" : "Change rating")) {
                                open(.rate(order.id))
                            }
                            SecondaryButton(title: Text("Get help")) {
                                open(.help(order.id))
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    private func summary(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                DishPhoto(imageName: order.item.imageName)
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: order.title)
                        .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                        .foregroundStyle(Color.chopTextPrimary)

                    Text(verbatim: "\(order.item.kitchen) · #\(order.id)")
                        .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                        .foregroundStyle(Color.chopTextSecondary)

                    if let rating = order.rating {
                        Text(verbatim: String(repeating: "★", count: rating) + String(repeating: "☆", count: 5 - rating))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.chopGolden)
                            .accessibilityLabel(Text("Rated \(rating) out of 5"))
                    }
                }

                Spacer(minLength: 0)
            }

            detail("Delivered", value: (order.deliveredAt ?? order.placedAt).formatted(date: .abbreviated, time: .shortened))
            detail("To", value: order.addressName)
            detail("Rider", value: "\(order.riderName) K.")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .chopCard()
    }

    private func costs(_ order: Order) -> some View {
        VStack(spacing: 10) {
            detail("Food", value: order.item.price.ugx)
            detail("Delivery", value: MenuItem.deliveryFee.ugx)

            Rectangle()
                .fill(.white.opacity(0.1))
                .frame(height: 1)

            detail("Total", value: order.total.ugx, isStrong: true)
            detail(order.isPaid ? "Paid with" : "Paid in", value: order.isPaid ? order.paymentLabel : String(localized: "Cash to rider"))
        }
        .padding(16)
        .chopCard()
    }

    private func detail(_ title: LocalizedStringResource, value: String, isStrong: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.jakarta(isStrong ? .semibold : .regular, size: 15, relativeTo: .subheadline))
                .foregroundStyle(isStrong ? Color.chopTextPrimary : Color.chopTextSecondary)

            Spacer(minLength: 12)

            Text(verbatim: value)
                .font(.jakarta(isStrong ? .bold : .medium, size: isStrong ? 17 : 15, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Rating

/// Rate a delivered order with stars and a few words.
struct RateOrderView: View {
    let session: AppSession
    let orderID: Order.ID

    @Environment(\.dismiss) private var dismiss
    @State private var stars = 0
    @State private var notes: Set<String> = []

    /// Things to say about a good order, or a poor one.
    private var noteOptions: [String] {
        if stars >= 4 {
            [String(localized: "Tasty"), String(localized: "Hot on arrival"), String(localized: "Good portion"), String(localized: "Fast rider"), String(localized: "Just right heat")]
        } else {
            [String(localized: "Arrived cold"), String(localized: "Too slow"), String(localized: "Small portion"), String(localized: "Too spicy"), String(localized: "Not spicy enough")]
        }
    }

    var body: some View {
        ChopSheet(title: "Rate your order") {
            ScrollView {
                if let order = session.order(withID: orderID) {
                    VStack(spacing: 0) {
                        DishPhoto(imageName: order.item.imageName)
                            .frame(width: 88, height: 88)
                            .clipShape(Circle())
                            .overlay {
                                Circle().strokeBorder(.white.opacity(0.2), lineWidth: 1)
                            }
                            .padding(.top, 12)
                            .accessibilityHidden(true)

                        Text("How was the \(order.item.name.lowercased())?")
                            .font(.jakarta(.bold, size: 22, relativeTo: .title2))
                            .foregroundStyle(Color.chopTextPrimary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 16)

                        Text(verbatim: order.item.kitchen)
                            .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                            .foregroundStyle(Color.chopTextSecondary)
                            .padding(.top, 4)

                        starRow
                            .padding(.top, 22)

                        if stars > 0 {
                            notesGrid
                                .padding(.top, 22)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        SpiceNote(text: String(localized: "I use your ratings to choose what to suggest next."))
                            .padding(.top, 22)

                        PrimaryButton(title: "Submit rating") {
                            session.rate(orderID, stars: stars, notes: noteOptions.filter(notes.contains))
                            dismiss()
                        }
                        .disabled(stars == 0)
                        .opacity(stars == 0 ? 0.5 : 1)
                        .padding(.top, 18)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                    .onAppear {
                        stars = order.rating ?? 0
                        notes = Set(order.ratingNotes)
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: stars)
        }
        .presentationDetents([.large])
    }

    private var starRow: some View {
        HStack(spacing: 10) {
            ForEach(1...5, id: \.self) { value in
                Button {
                    withAnimation(.spring(duration: 0.3, bounce: 0.5)) {
                        // Notes for good and poor orders differ, so start them again.
                        if (value >= 4) != (stars >= 4) {
                            notes = []
                        }
                        stars = value
                    }
                } label: {
                    Image(systemName: value <= stars ? "star.fill" : "star")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(value <= stars ? Color.chopGolden : Color.chopTextSecondary)
                        .scaleEffect(value <= stars ? 1.08 : 1)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("\(value) stars"))
                .accessibilityAddTraits(value == stars ? .isSelected : [])
            }
        }
    }

    private var notesGrid: some View {
        // Two or three chips to a row, depending on their width.
        VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: noteOptions.count, by: 2)), id: \.self) { start in
                HStack(spacing: 8) {
                    ForEach(noteOptions[start..<min(start + 2, noteOptions.count)], id: \.self) { note in
                        ChoiceChip(verbatim: note, isSelected: notes.contains(note)) {
                            withAnimation(.spring(duration: 0.3, bounce: 0.3)) {
                                if notes.contains(note) {
                                    notes.remove(note)
                                } else {
                                    notes.insert(note)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Rider chat

/// Messages between the person and their rider.
struct RiderChatView: View {
    let session: AppSession
    let orderID: Order.ID

    @State private var draft = ""
    @FocusState private var isFieldFocused: Bool

    private var messages: [RiderMessage] {
        session.riderMessages[orderID] ?? []
    }

    private var riderName: String {
        session.order(withID: orderID)?.riderName ?? String(localized: "Rider")
    }

    private let quickReplies = [
        String(localized: "I’m at the gate"),
        String(localized: "Call me when you arrive"),
        String(localized: "Please bring change"),
        String(localized: "Leave it with the guard")
    ]

    var body: some View {
        ChopSheet(title: "Message \(riderName)") {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 10) {
                            if messages.isEmpty {
                                Text("Send \(riderName) a note about where to find you.")
                                    .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                                    .foregroundStyle(Color.chopTextSecondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.top, 40)
                                    .padding(.horizontal, 32)
                            }

                            ForEach(messages) { message in
                                bubble(message)
                                    .transition(.scale(scale: 0.85, anchor: message.isMine ? .bottomTrailing : .bottomLeading).combined(with: .opacity))
                            }

                            Color.clear
                                .frame(height: 1)
                                .id("end")
                        }
                        .padding(16)
                        .animation(.spring(duration: 0.4, bounce: 0.2), value: messages.count)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: messages.count) {
                        withAnimation(.smooth(duration: 0.3)) {
                            proxy.scrollTo("end", anchor: .bottom)
                        }
                    }
                }

                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(quickReplies, id: \.self) { reply in
                            ChoiceChip(verbatim: reply, isSelected: false) {
                                session.sendToRider(reply, orderID: orderID)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollIndicators(.hidden)

                MessageComposer(placeholder: "Message", text: $draft, isFocused: $isFieldFocused) {
                    session.sendToRider(draft.trimmingCharacters(in: .whitespacesAndNewlines), orderID: orderID)
                    draft = ""
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: messages.count)
        }
        .presentationDetents([.medium, .large])
    }

    private func bubble(_ message: RiderMessage) -> some View {
        Text(verbatim: message.text)
            .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
            .foregroundStyle(message.isMine ? .white : Color.chopTextPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                if message.isMine {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LinearGradient.chopBrand)
                } else {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white.opacity(0.1))
                }
            }
            .frame(maxWidth: .infinity, alignment: message.isMine ? .trailing : .leading)
            .padding(message.isMine ? .leading : .trailing, 48)
            .accessibilityLabel(message.isMine ? Text("You: \(message.text)") : Text("\(riderName): \(message.text)"))
    }
}

/// A text field with a send button, used in the chats.
struct MessageComposer: View {
    let placeholder: LocalizedStringResource
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    let onSend: () -> Void

    private var isEmpty: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        HStack(spacing: 10) {
            TextField(String(localized: placeholder), text: $text, axis: .vertical)
                .font(.jakarta(.regular, size: 16, relativeTo: .body))
                .foregroundStyle(Color.chopTextPrimary)
                .tint(.chopMandarinLight)
                .lineLimit(1...4)
                .focused(isFocused)
                .submitLabel(.send)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(.white.opacity(isFocused.wrappedValue ? 0.3 : 0.14), lineWidth: 1)
                }
                // Return sends, as in a messaging app.
                .onChange(of: text) { _, newValue in
                    if newValue.hasSuffix("\n") {
                        text = String(newValue.dropLast())
                        if !isEmpty {
                            onSend()
                        }
                    }
                }

            Button(action: onSend) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(LinearGradient.chopBrand, in: Circle())
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.92))
            .disabled(isEmpty)
            .opacity(isEmpty ? 0.45 : 1)
            .accessibilityLabel("Send")
        }
    }
}

#Preview("Receipt") {
    ReceiptView(session: .sample(withPastOrder: true), orderID: 2481, open: { _ in })
}

#Preview("Rate") {
    RateOrderView(session: .sample(withPastOrder: true), orderID: 2481)
}

#Preview("Rider chat") {
    RiderChatView(session: .sampleOnTheWay(), orderID: 2481)
}
