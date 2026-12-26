//
//  AccountSheets.swift
//  Chopnow
//

import SwiftUI
import UIKit

// The smaller screens of the main app, each shown as a sheet: addresses, ways to pay,
// email updates, profile, settings and notifications.

private extension View {
    /// The translucent row background used in these lists.
    func chopRow() -> some View {
        listRowBackground(Color.white.opacity(0.06))
    }
}

private extension Text {
    func rowTitle() -> some View {
        font(.jakarta(.medium, size: 16, relativeTo: .body))
            .foregroundStyle(Color.chopTextPrimary)
    }

    func rowDetail() -> some View {
        font(.jakarta(.regular, size: 13, relativeTo: .footnote))
            .foregroundStyle(Color.chopTextSecondary)
    }
}

// MARK: - Addresses

/// Where orders are delivered: pick one, add another, or remove one.
struct AddressBookView: View {
    let session: AppSession
    var placeService: any DeliveryPlaceFinding = LiveDeliveryPlaceService()

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [DeliveryPlace] = []
    @State private var isSearching = false
    @State private var isLocating = false
    @State private var notice: String?

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ChopSheet(title: "Delivery address") {
            List {
                if !session.addresses.isEmpty {
                    Section {
                        ForEach(session.addresses) { address in
                            Button {
                                session.selectAddress(address.id)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "mappin.and.ellipse")
                                        .foregroundStyle(Color.chopMandarinLight)
                                        .frame(width: 24)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(verbatim: address.name).rowTitle()
                                        if let line = address.street ?? address.area {
                                            Text(verbatim: line).rowDetail()
                                        }
                                    }

                                    Spacer(minLength: 8)

                                    if address.id == session.address?.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(Color.chopMandarinLight)
                                            .accessibilityLabel("Selected")
                                    }
                                }
                            }
                            .chopRow()
                            .swipeActions {
                                if session.addresses.count > 1 {
                                    Button("Remove", role: .destructive) {
                                        session.removeAddress(address.id)
                                    }
                                }
                            }
                        }
                    } header: {
                        Text("Deliver to")
                    } footer: {
                        if session.addresses.count > 1 {
                            Text("Swipe an address to remove it.")
                        }
                    }
                }

                Section {
                    Button {
                        Task {
                            await useCurrentLocation()
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "location.fill")
                                .foregroundStyle(Color.chopMandarinLight)
                                .frame(width: 24)
                            Text(isLocating ? "Finding you…" : "Use my current location").rowTitle()
                            Spacer()
                            if isLocating {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isLocating)
                    .chopRow()

                    TextField("Search a landmark or place", text: $query)
                        .font(.jakarta(.regular, size: 16, relativeTo: .body))
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .chopRow()

                    if isSearching {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                        .chopRow()
                    }

                    ForEach(results) { place in
                        Button {
                            session.add(SavedAddress(place: place))
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: place.name).rowTitle()
                                if let street = place.street {
                                    Text(verbatim: street).rowDetail()
                                }
                            }
                        }
                        .chopRow()
                    }
                } header: {
                    Text("Add an address")
                } footer: {
                    if let notice {
                        Text(verbatim: notice)
                    } else if !trimmedQuery.isEmpty, !isSearching, results.isEmpty {
                        Text("No places found for “\(trimmedQuery)”.")
                    }
                }
            }
        }
        // Search again a moment after the person stops typing.
        .task(id: trimmedQuery) {
            guard !trimmedQuery.isEmpty else {
                results = []
                isSearching = false
                return
            }
            isSearching = true
            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch {
                return
            }
            let found = await placeService.places(matching: trimmedQuery)
            guard !Task.isCancelled else { return }
            results = found
            isSearching = false
        }
    }

    private func useCurrentLocation() async {
        isLocating = true
        notice = nil
        let place = await placeService.currentPlace()
        isLocating = false

        if let place {
            session.add(SavedAddress(place: place, landmark: place.landmarks.first))
            dismiss()
        } else {
            notice = String(localized: "I couldn’t get your location. Search for a landmark near you instead.")
        }
    }
}

// MARK: - Payment

/// Ways to pay: mobile money numbers and cash. Pick one, add a number, or remove one.
struct PaymentMethodsView: View {
    let session: AppSession

    @Environment(\.dismiss) private var dismiss
    @State private var newNumber = ""
    @State private var notice: String?

    var body: some View {
        ChopSheet(title: "Pay with") {
            List {
                Section {
                    ForEach(session.paymentMethods) { method in
                        Button {
                            session.selectPayment(method.id)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                PaymentTile(method: method)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: method.label).rowTitle()
                                    Text(method.isCash ? "Pay the rider when your food arrives" : "Approve with your PIN on your phone").rowDetail()
                                }

                                Spacer(minLength: 8)

                                if method.id == session.payment.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color.chopMandarinLight)
                                        .accessibilityLabel("Selected")
                                }
                            }
                        }
                        .chopRow()
                        .swipeActions {
                            if !method.isCash, session.paymentMethods.count > 2 {
                                Button("Remove", role: .destructive) {
                                    session.removePayment(method.id)
                                }
                            }
                        }
                    }
                }

                Section {
                    HStack(spacing: 10) {
                        Text(verbatim: "+256")
                            .font(.jakarta(.medium, size: 16, relativeTo: .body))
                            .foregroundStyle(Color.chopTextSecondary)

                        TextField("77X XXX XXX", text: $newNumber)
                            .font(.jakarta(.regular, size: 16, relativeTo: .body))
                            .keyboardType(.numberPad)
                            .textContentType(.telephoneNumber)
                    }
                    .chopRow()

                    Button("Add number", action: addNumber)
                        .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                        .disabled(newNumber.filter(\.isWholeNumber).count < 9)
                        .chopRow()
                } header: {
                    Text("Add a mobile money number")
                } footer: {
                    Text(verbatim: notice ?? String(localized: "MTN MoMo and Airtel Money numbers work."))
                }
            }
        }
    }

    private func addNumber() {
        guard let digits = PaymentMethod.nationalDigits(from: newNumber) else {
            notice = String(localized: "That doesn’t look like an MTN or Airtel number. Check it and try again.")
            return
        }
        session.addMobileMoney(digits: digits)
        dismiss()
    }
}

// MARK: - Email updates

/// Which emails Chopnow sends.
struct EmailUpdatesView: View {
    let session: AppSession

    var body: some View {
        ChopSheet(title: "Email updates") {
            List {
                Section {
                    toggle("Orders and delivery", detail: "Receipts and delivery updates", keyPath: \.ordersAndDelivery)
                    toggle("Weekly picks from Spice", detail: "A few dishes chosen for you", keyPath: \.weeklyPicks)
                    toggle("Offers from kitchens", detail: "Discounts near you", keyPath: \.kitchenOffers)
                } footer: {
                    Text("Sent to \(session.email).")
                }
            }
        }
    }

    private func toggle(
        _ title: LocalizedStringResource,
        detail: LocalizedStringResource,
        keyPath: WritableKeyPath<EmailPreferences, Bool>
    ) -> some View {
        Toggle(isOn: Binding(
            get: { session.emailPreferences[keyPath: keyPath] },
            set: { isOn in
                var preferences = session.emailPreferences
                preferences[keyPath: keyPath] = isOn
                session.update(preferences)
            }
        )) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).rowTitle()
                Text(detail).rowDetail()
            }
        }
        .tint(.chopMandarin)
        .chopRow()
    }
}

// MARK: - Edit profile

/// Change the name and email on the account.
struct EditProfileView: View {
    let session: AppSession

    @Environment(\.dismiss) private var dismiss
    @State private var firstName = ""
    @State private var email = ""

    private var trimmedName: String {
        firstName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isValid: Bool {
        guard !trimmedName.isEmpty else { return false }
        let parts = trimmedEmail.split(separator: "@")
        return parts.count == 2 && parts[1].contains(".") && !trimmedEmail.contains(" ")
    }

    var body: some View {
        ChopSheet(title: "Edit profile") {
            List {
                Section("First name") {
                    TextField("First name", text: $firstName)
                        .font(.jakarta(.regular, size: 16, relativeTo: .body))
                        .textContentType(.givenName)
                        .chopRow()
                }

                Section("Email") {
                    TextField("Email", text: $email)
                        .font(.jakarta(.regular, size: 16, relativeTo: .body))
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .chopRow()
                }

                Section {
                    LabeledContent {
                        Text(verbatim: "+256 \(session.phoneDigits.prefix(3)) \(session.phoneDigits.dropFirst(3).prefix(3)) \(session.phoneDigits.dropFirst(6))")
                    } label: {
                        Text("Phone").rowTitle()
                    }
                    .chopRow()
                } footer: {
                    Text("Your phone number was verified when you signed up and can’t be changed here.")
                }

                Section {
                    Button("Save") {
                        session.updateProfile(firstName: trimmedName, email: trimmedEmail)
                        dismiss()
                    }
                    .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                    .disabled(!isValid)
                    .chopRow()
                }
            }
        }
        .onAppear {
            firstName = session.firstName
            email = session.email
        }
    }
}

// MARK: - Settings

/// App settings: account details, order alerts, location access and the app version.
struct SettingsView: View {
    let session: AppSession

    @Environment(\.openURL) private var openURL
    @State private var alerts: OrderAlerts.Permission = .notAsked
    /// The screen opened from a row, shown over Settings.
    @State private var detail: MainRoute?

    var body: some View {
        ChopSheet(title: "Settings") {
            List {
                Section("Account") {
                    link("Edit profile", value: session.firstName, route: .editProfile)
                    link("Delivery address", value: session.placeName, route: .addresses)
                    link("Pay with", value: session.payment.label, route: .payment)
                    link("Email updates", value: nil, route: .emailUpdates)
                }

                Section {
                    Button {
                        Task {
                            await changeAlerts()
                        }
                    } label: {
                        row("Order alerts", value: alertsValue)
                    }
                    .chopRow()

                    Button {
                        openSystemSettings()
                    } label: {
                        row("Location access", value: String(localized: "Open Settings"))
                    }
                    .chopRow()
                } header: {
                    Text("Permissions")
                } footer: {
                    Text("Alerts tell you when your food is cooking, on the way and at your gate.")
                }

                Section("About") {
                    LabeledContent {
                        Text(verbatim: version)
                    } label: {
                        Text("Version").rowTitle()
                    }
                    .chopRow()
                }
            }
        }
        .task {
            alerts = await OrderAlerts.permission()
        }
        .sheet(item: $detail) { route in
            switch route {
            case .editProfile: EditProfileView(session: session)
            case .addresses: AddressBookView(session: session)
            case .payment: PaymentMethodsView(session: session)
            default: EmailUpdatesView(session: session)
            }
        }
    }

    private var alertsValue: String {
        switch alerts {
        case .notAsked: String(localized: "Turn on")
        case .allowed: String(localized: "On")
        case .denied: String(localized: "Off · Open Settings")
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private func changeAlerts() async {
        switch alerts {
        case .notAsked:
            await OrderAlerts.requestPermission()
            alerts = await OrderAlerts.permission()
        case .allowed, .denied:
            // Only iOS Settings can change an answer already given.
            openSystemSettings(UIApplication.openNotificationSettingsURLString)
        }
    }

    private func openSystemSettings(_ address: String = UIApplication.openSettingsURLString) {
        if let url = URL(string: address) {
            openURL(url)
        }
    }

    private func link(_ title: LocalizedStringResource, value: String?, route: MainRoute) -> some View {
        Button {
            detail = route
        } label: {
            row(title, value: value)
        }
        .chopRow()
    }

    private func row(_ title: LocalizedStringResource, value: String?) -> some View {
        HStack(spacing: 12) {
            Text(title).rowTitle()
            Spacer(minLength: 8)
            if let value {
                Text(verbatim: value)
                    .rowDetail()
                    .lineLimit(1)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.chopTextSecondary)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Notifications

/// Order news, newest first.
struct NotificationsView: View {
    let session: AppSession
    let onOpenOrder: (Order.ID) -> Void

    var body: some View {
        ChopSheet(title: "Notifications") {
            List {
                ForEach(session.activity) { event in
                    Button {
                        onOpenOrder(event.orderID)
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: event.systemImage)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(LinearGradient.chopBrand, in: Circle())
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(verbatim: event.title).rowTitle()
                                Text(verbatim: event.detail).rowDetail()
                                Text(verbatim: "#\(event.orderID) · \(event.date.formatted(.relative(presentation: .named)))")
                                    .font(.jakarta(.regular, size: 12, relativeTo: .caption))
                                    .foregroundStyle(Color.chopTextSecondary.opacity(0.8))
                            }
                        }
                    }
                    .chopRow()
                }
            }
            .overlay {
                if session.activity.isEmpty {
                    ContentUnavailableView(
                        "No notifications yet",
                        systemImage: "bell",
                        description: Text("News about your orders will show up here.")
                    )
                }
            }
        }
        .onAppear {
            session.markActivitySeen()
        }
    }
}

#Preview("Addresses") {
    AddressBookView(session: .sample(), placeService: SampleDeliveryPlaceService())
}

#Preview("Payment") {
    PaymentMethodsView(session: .sample())
}

#Preview("Settings") {
    SettingsView(session: .sample())
}
