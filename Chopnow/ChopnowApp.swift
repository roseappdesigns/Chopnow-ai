//
//  ChopnowApp.swift
//  Chopnow
//
//  Created by Rose Visuals on 21/12/2026.
//

import SwiftUI
import SwiftData

@main
struct ChopnowApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    /// The part of the app on screen.
    private enum Stage {
        case onboarding
        case account
        case main
    }

    /// Onboarding and account creation show on every launch for now, while the rest of the
    /// app is being built.
    @State private var stage: Stage = .onboarding
    /// Kept here so the answers survive a trip to the account screens and back.
    @State private var onboarding = OnboardingViewModel()
    @State private var account = AccountViewModel()
    /// The signed-in person and their orders. Set when account creation finishes.
    @State private var session: AppSession?

    var body: some Scene {
        WindowGroup {
            ZStack {
                switch stage {
                case .onboarding:
                    OnboardingFlowView(viewModel: onboarding) {
                        show(.account)
                    }
                    .transition(.opacity)

                case .account:
                    AccountFlowView(viewModel: account) {
                        onboarding.reopenLastQuestion()
                        show(.onboarding)
                    } onFinish: {
                        session = makeSession()
                        show(.main)
                    }
                    .transition(.opacity)

                case .main:
                    if let session {
                        MainTabView(session: session) {
                            signOut()
                        }
                        .transition(.opacity)
                    }
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }

    /// Carries what onboarding and account creation learned into the main app.
    private func makeSession() -> AppSession {
        let place = onboarding.deliveryPlace
        let placeName = [place?.shortName, onboarding.selectedLandmark?.inlineName]
            .compactMap { $0 }
            .joined(separator: " · ")

        return AppSession(
            firstName: account.firstName.trimmingCharacters(in: .whitespacesAndNewlines),
            email: account.email,
            phoneDigits: account.phoneDigits,
            placeName: placeName.isEmpty ? String(localized: "Add a delivery address") : placeName,
            areaName: place?.area ?? place?.shortName ?? String(localized: "Kampala"),
            tasteTags: onboarding.dishes.filter { onboarding.selectedDishIDs.contains($0.id) }.map(\.name),
            budgetTitle: onboarding.selectedBudget.map { String(localized: $0.title) },
            emailPreferences: account.preferences
        )
    }

    /// Ends the session and starts again from the first screen.
    private func signOut() {
        session?.signOut()
        onboarding = OnboardingViewModel()
        account = AccountViewModel()
        show(.onboarding)
        session = nil
    }

    private func show(_ newStage: Stage) {
        withAnimation(.easeInOut(duration: 0.4)) {
            stage = newStage
        }
    }
}
