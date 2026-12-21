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
                    AccountFlowView {
                        onboarding.reopenLastQuestion()
                        show(.onboarding)
                    } onFinish: {
                        show(.main)
                    }
                    .transition(.opacity)

                case .main:
                    ContentView()
                        .transition(.opacity)
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }

    private func show(_ newStage: Stage) {
        withAnimation(.easeInOut(duration: 0.4)) {
            stage = newStage
        }
    }
}
