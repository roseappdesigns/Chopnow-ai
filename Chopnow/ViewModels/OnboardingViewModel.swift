//
//  OnboardingViewModel.swift
//  Chopnow
//

import Foundation
import CoreLocation
import Observation

/// Drives the first-launch flow: splash, three intro pages, the taste, budget and location
/// questions, then the summary of what Spice has learned.
@Observable
final class OnboardingViewModel {
    enum Step: Hashable {
        case splash
        case intro
        case taste
        case budget
        case location
        case deliveryPlace
        case summary
    }

    /// What the location step is doing right now.
    enum LocationStatus: Equatable {
        case idle
        /// Waiting for permission or a location fix.
        case locating
        /// Permission was refused or no location could be found.
        case unavailable
    }

    private(set) var step: Step = .splash
    private(set) var introPage: OnboardingIntroPage = .crave
    private(set) var selectedDishIDs: Set<Dish.ID> = []
    private(set) var selectedRestrictions: Set<DietaryRestriction> = []
    /// Becomes true once the person finishes or skips the last onboarding step.
    private(set) var isFinished = false

    let introPages = OnboardingIntroPage.allCases
    let dishes = Dish.onboardingPicks
    let suggestions = DishSuggestion.introSamples
    let restrictions = DietaryRestriction.allCases
    let budgets = BudgetRange.allCases

    /// The budget card currently in the middle of the carousel.
    var highlightedBudget: BudgetRange = .suggested
    /// The budget the person confirmed. Nil if they skipped the question.
    private(set) var selectedBudget: BudgetRange?

    private(set) var locationStatus: LocationStatus = .idle
    /// Whether the sheet for typing a landmark is showing.
    var isShowingLandmarkSearch = false
    /// Where to deliver. Nil until the person shares their location or types a landmark.
    private(set) var deliveryPlace: DeliveryPlace?
    /// The landmark the rider should come to. Nil if the place has none.
    private(set) var selectedLandmark: DeliveryPlace.Landmark?
    /// The person's latest position, kept up to date once they allow location access.
    private(set) var userLocation: CLLocation?
    private var locationTrackingTask: Task<Void, Never>?
    /// True once the person confirms the delivery place.
    private(set) var hasConfirmedDeliveryPlace = false

    /// The progress shown by the screen before this one, so the bar can grow from there.
    private(set) var previousQuestionProgress = 0.0

    /// Sample figure until kitchens come from the server.
    let nearbyKitchenCount = 38

    private let placeService: any DeliveryPlaceFinding

    init(placeService: any DeliveryPlaceFinding = LiveDeliveryPlaceService()) {
        self.placeService = placeService
    }

    /// How far through the three questions the person is.
    var questionProgress: Double {
        Self.progress(for: step)
    }

    private static func progress(for step: Step) -> Double {
        switch step {
        case .splash, .intro: 0
        case .taste: 1.0 / 3.0
        case .budget: 2.0 / 3.0
        case .location, .deliveryPlace, .summary: 1
        }
    }

    private func move(to newStep: Step) {
        previousQuestionProgress = Self.progress(for: step)
        step = newStep
    }

    // MARK: - Navigation

    var isOnLastIntroPage: Bool {
        introPage == introPages.last
    }

    /// Moves from the splash screen to the first intro page.
    func finishSplash() {
        guard step == .splash else { return }
        step = .intro
    }

    /// The primary button: next intro page, then the taste question, then done.
    func advance() {
        switch step {
        case .splash:
            finishSplash()
        case .intro:
            if let next = OnboardingIntroPage(rawValue: introPage.rawValue + 1) {
                introPage = next
            } else {
                move(to: .taste)
            }
        case .taste:
            move(to: .budget)
        case .budget:
            selectedBudget = highlightedBudget
            move(to: .location)
        case .location:
            // The location screen moves on by itself once a place is found.
            break
        case .deliveryPlace:
            hasConfirmedDeliveryPlace = true
            move(to: .summary)
        case .summary:
            isFinished = true
        }
    }

    /// Steps back one screen. Does nothing on the first intro page.
    func goBack() {
        switch step {
        case .splash:
            break
        case .intro:
            if let previous = OnboardingIntroPage(rawValue: introPage.rawValue - 1) {
                introPage = previous
            }
        case .taste:
            move(to: .intro)
        case .budget:
            move(to: .taste)
        case .location:
            move(to: .budget)
        case .deliveryPlace:
            move(to: .location)
        case .summary:
            break
        }
    }

    /// Reopens the last question after onboarding has finished, e.g. when the person goes
    /// back from the account screens.
    func reopenLastQuestion() {
        isFinished = false
        move(to: deliveryPlace == nil ? .location : .deliveryPlace)
    }

    /// Skips the intro pages, or the current question.
    func skip() {
        switch step {
        case .splash, .intro:
            move(to: .taste)
        case .taste:
            move(to: .budget)
        case .budget:
            selectedBudget = nil
            move(to: .location)
        case .location, .deliveryPlace:
            hasConfirmedDeliveryPlace = false
            move(to: .summary)
        case .summary:
            isFinished = true
        }
    }

    // MARK: - Taste question

    func isSelected(_ dish: Dish) -> Bool {
        selectedDishIDs.contains(dish.id)
    }

    func toggle(_ dish: Dish) {
        if selectedDishIDs.contains(dish.id) {
            selectedDishIDs.remove(dish.id)
        } else {
            selectedDishIDs.insert(dish.id)
        }
    }

    func isSelected(_ restriction: DietaryRestriction) -> Bool {
        selectedRestrictions.contains(restriction)
    }

    func toggle(_ restriction: DietaryRestriction) {
        if selectedRestrictions.contains(restriction) {
            selectedRestrictions.remove(restriction)
        } else {
            selectedRestrictions.insert(restriction)
        }
    }

    /// Spice's read-back of the favourites picked so far, e.g. "Noted: grilled, smoky, with a little heat".
    /// Nil until at least one dish is selected.
    var tasteNote: String? {
        let notes = dishes
            .filter { selectedDishIDs.contains($0.id) }
            .sorted { $0.tasteNoteRank < $1.tasteNoteRank }
            .prefix(3)
            .map(\.tasteNote)
        guard !notes.isEmpty else { return nil }
        return "Noted: " + notes.joined(separator: ", ")
    }

    // MARK: - Budget question

    /// Spice's comment under the budget cards. For the suggested range it names up to two of
    /// the person's favourites, e.g. "Rolex and muchomo nights usually land here…".
    var budgetNote: String {
        let favourites = dishes
            .filter { selectedDishIDs.contains($0.id) }
            .prefix(2)
            .enumerated()
            .map { index, dish in index == 0 ? dish.name : dish.name.lowercased() }

        guard highlightedBudget == .suggested, !favourites.isEmpty else {
            return String(localized: highlightedBudget.spiceNote)
        }
        return String(localized: "\(favourites.formatted(.list(type: .and))) nights usually land here, so I started you at \(String(localized: highlightedBudget.title)).")
    }

    // MARK: - Location

    /// Asks for the person's location and, if it is found, moves on to confirm where to deliver.
    /// If it cannot be found, offers to type a landmark instead.
    func requestLocation() async {
        guard locationStatus != .locating else { return }
        locationStatus = .locating

        let place = await placeService.currentPlace()
        // The person may have skipped or gone back while waiting.
        guard step == .location else {
            locationStatus = .idle
            return
        }

        if let place {
            locationStatus = .idle
            startTrackingLocation()
            show(place)
        } else {
            locationStatus = .unavailable
            isShowingLandmarkSearch = true
        }
    }

    /// Follows the person's position from now on. Only called once they have allowed access.
    private func startTrackingLocation() {
        guard locationTrackingTask == nil else { return }
        let updates = placeService.locationUpdates()
        locationTrackingTask = Task { [weak self] in
            for await location in updates {
                guard let self else { return }
                self.userLocation = location
            }
        }
    }

    /// Places matching what the person typed in the landmark search.
    func searchPlaces(matching query: String) async -> [DeliveryPlace] {
        await placeService.places(matching: query)
    }

    /// Uses a place picked from the landmark search.
    func choose(_ place: DeliveryPlace) async {
        let detailed = await placeService.addingLandmarks(to: place)
        isShowingLandmarkSearch = false
        guard step == .location else { return }
        show(detailed)
    }

    private func show(_ place: DeliveryPlace) {
        deliveryPlace = place
        selectedLandmark = place.landmarks.first
        move(to: .deliveryPlace)
    }

    func select(_ landmark: DeliveryPlace.Landmark) {
        selectedLandmark = landmark
    }

    /// The confirm button on the delivery screen, e.g. "Deliver to main gate".
    var deliverButtonTitle: String {
        if let selectedLandmark {
            String(localized: "Deliver to \(selectedLandmark.inlineName)")
        } else {
            String(localized: "Deliver here")
        }
    }

    // MARK: - Summary

    /// What Spice has learned so far, one line per answered question.
    var summaryLines: [String] {
        var lines: [String] = []

        let favourites = dishes
            .filter { selectedDishIDs.contains($0.id) }
            .map { $0.name.lowercased() }
        if !favourites.isEmpty {
            lines.append(String(localized: "Loves \(favourites.formatted(.list(type: .and)))"))
        }

        let avoided = restrictions
            .filter { selectedRestrictions.contains($0) }
            .map { String(localized: $0.title) }
        if !avoided.isEmpty {
            lines.append(avoided.joined(separator: ", "))
        }

        if let selectedBudget {
            lines.append(String(localized: selectedBudget.summary))
        }

        if hasConfirmedDeliveryPlace, let deliveryPlace {
            if let selectedLandmark {
                lines.append("\(deliveryPlace.shortName), \(selectedLandmark.inlineName)")
            } else {
                lines.append(deliveryPlace.shortName)
            }
        }

        return lines
    }

    /// The line under the summary title, e.g. "Matching your taste with 38 kitchens near Mulago."
    var summarySubtitle: String {
        if hasConfirmedDeliveryPlace, let deliveryPlace {
            let area = deliveryPlace.area ?? deliveryPlace.shortName
            return String(localized: "Matching your taste with \(nearbyKitchenCount) kitchens near \(area).")
        }
        return String(localized: "Matching your taste with kitchens around Kampala.")
    }
}
