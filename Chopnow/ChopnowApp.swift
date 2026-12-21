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

    /// Onboarding shows on every launch for now, while the rest of the app is being built.
    @State private var hasFinishedOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasFinishedOnboarding {
                ContentView()
                    .transition(.opacity)
            } else {
                OnboardingFlowView {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        hasFinishedOnboarding = true
                    }
                }
                .transition(.opacity)
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
