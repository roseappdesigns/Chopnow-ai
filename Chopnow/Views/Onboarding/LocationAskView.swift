//
//  LocationAskView.swift
//  Chopnow
//

import SwiftUI
import MapKit
import CoreLocation

/// O7 · "Can I use your location?" Spice explains why before iOS shows its own permission alert.
struct LocationAskView: View {
    @Bindable var viewModel: OnboardingViewModel
    let spiceNamespace: Namespace.ID

    @State private var hasAppeared = false

    private struct Reason: Identifiable {
        let systemImage: String
        let title: LocalizedStringResource
        let detail: LocalizedStringResource
        var id: String { systemImage }
    }

    private let reasons = [
        Reason(systemImage: "mappin.and.ellipse", title: "Kitchens that reach you", detail: "Only food that gets to you hot."),
        Reason(systemImage: "scooter", title: "Your rider finds the gate", detail: "Your pin goes to your rider only."),
        Reason(systemImage: "lock", title: "Only while you use Chopnow", detail: "Never in the background.")
    ]

    private var isLocating: Bool {
        viewModel.locationStatus == .locating
    }

    var body: some View {
        VStack(spacing: 0) {
            QuestionTopBar(viewModel: viewModel)
                .padding(.horizontal, 16)

            // The map shows through this gap.
            Spacer(minLength: 170)

            SpiceQuestionHeader(title: "Can I use your location?", spiceNamespace: spiceNamespace)
                .padding(.horizontal, 16)
                .staggeredEntrance(isVisible: hasAppeared, index: 0)

            VStack(alignment: .leading, spacing: 20) {
                ForEach(Array(reasons.enumerated()), id: \.element.id) { index, reason in
                    reasonRow(reason)
                        .staggeredEntrance(isVisible: hasAppeared, index: index + 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 22)

            Spacer(minLength: 24)
                .frame(maxHeight: 56)

            buttons
                .padding(.horizontal, 16)
                .padding(.bottom, 7)
        }
        .background(alignment: .top) {
            // A map fills the space behind the status bar with a blurred copy of itself;
            // clip that away so the map fades cleanly into the background.
            LocationPreviewMap(isSearching: isLocating)
                .frame(height: 380)
                .clipped()
        }
        .onAppear {
            hasAppeared = true
        }
        .sheet(isPresented: $viewModel.isShowingLandmarkSearch) {
            LandmarkSearchView(viewModel: viewModel)
        }
    }

    // MARK: - Reasons

    private func reasonRow(_ reason: Reason) -> some View {
        HStack(spacing: 16) {
            Image(systemName: reason.systemImage)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Color.chopMandarinLight)
                .frame(width: 42, height: 42)
                .background(Color.chopBrandTint.opacity(0.9), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.chopMandarin.opacity(0.25), lineWidth: 1)
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(reason.title)
                    .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Color.chopTextPrimary)

                Text(reason.detail)
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Buttons

    private var buttons: some View {
        VStack(spacing: 12) {
            Button {
                viewModel.isShowingLandmarkSearch = true
            } label: {
                Text("Type a landmark instead")
                    .font(.jakarta(.medium, size: 16, relativeTo: .body))
                    .foregroundStyle(Color.chopTextPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 52)
                    .background(.white.opacity(0.07), in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1)
                    }
            }
            .buttonStyle(PressScaleButtonStyle(pressedScale: 0.97))

            PrimaryButton(title: isLocating ? "Finding you…" : "Allow location") {
                Task {
                    await viewModel.requestLocation()
                    // `requestLocation` changes the step itself; nothing more to do here.
                }
            }
            .disabled(isLocating)
            .animation(.smooth(duration: 0.3), value: isLocating)
        }
        .staggeredEntrance(isVisible: hasAppeared, index: 6)
    }
}

// MARK: - Map

/// A dimmed satellite view of Kampala with a pulsing "you are somewhere here" marker.
/// Decorative: the real location is not known yet.
private struct LocationPreviewMap: View {
    /// Speeds the pulse up while the location is being found.
    let isSearching: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cameraPosition: MapCameraPosition = .camera(
        MapCamera(centerCoordinate: Self.center, distance: 2600, heading: 0, pitch: 0)
    )

    /// Wandegeya, a busy junction near the middle of Kampala.
    private static let center = CLLocationCoordinate2D(latitude: 0.3312, longitude: 32.5738)

    var body: some View {
        Map(position: $cameraPosition, interactionModes: [])
            .mapStyle(.hybrid(elevation: .flat, pointsOfInterest: .excludingAll))
            .mapControlVisibility(.hidden)
            // Keep the Maps logo and legal link above the part that fades out.
            .safeAreaPadding(.bottom, 180)
            .overlay(Color.black.opacity(0.5))
            .overlay {
                marker
                    // Sit above the middle, in the part of the map the text does not cover.
                    .offset(y: -50)
            }
            // Fade into the background at the top, and behind the question at the bottom.
            .mask {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.14),
                        .init(color: .black, location: 0.5),
                        .init(color: .clear, location: 0.9)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                await drift()
            }
    }

    private var marker: some View {
        ZStack {
            Circle()
                .fill(Color.chopMandarin.opacity(0.28))
                .overlay {
                    Circle().strokeBorder(Color.chopMandarin.opacity(0.75), lineWidth: 1.5)
                }
                .frame(width: 120, height: 120)
                .phaseAnimator([false, true]) { content, isWide in
                    content
                        .scaleEffect(reduceMotion ? 1 : (isWide ? 1.08 : 0.9))
                        .opacity(isWide ? 0.75 : 1)
                } animation: { _ in
                    .easeInOut(duration: isSearching ? 0.6 : 1.8)
                }

            Circle()
                .fill(LinearGradient.chopBrand)
                .frame(width: 18, height: 18)
                .overlay {
                    Circle().strokeBorder(.white, lineWidth: 3)
                }
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
        }
    }

    /// Turns the map very slowly so the backdrop feels alive.
    private func drift() async {
        guard !reduceMotion else { return }
        let startDate = Date.now
        do {
            while true {
                try await Task.sleep(for: .milliseconds(33))
                let elapsed = Date.now.timeIntervalSince(startDate)
                cameraPosition = .camera(
                    MapCamera(
                        centerCoordinate: Self.center,
                        distance: 2600 - 250 * sin(elapsed * 0.12),
                        heading: elapsed * 0.8,
                        pitch: 0
                    )
                )
            }
        } catch {
            // The screen was dismissed; stop moving.
        }
    }
}

// MARK: - Landmark search

/// A sheet for people who would rather type where they are than share their location.
private struct LandmarkSearchView: View {
    let viewModel: OnboardingViewModel

    @State private var query = ""
    @State private var results: [DeliveryPlace] = []
    @State private var isSearching = false
    @State private var isChoosing = false
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        NavigationStack {
            List {
                if viewModel.locationStatus == .unavailable {
                    Text("I couldn’t get your location. Type a landmark near you instead.")
                        .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                        .foregroundStyle(Color.chopTextSecondary)
                        .listRowBackground(Color.clear)
                }

                ForEach(results) { place in
                    Button {
                        Task {
                            isChoosing = true
                            await viewModel.choose(place)
                            isChoosing = false
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: place.name)
                                .font(.jakarta(.semibold, size: 16, relativeTo: .body))
                                .foregroundStyle(Color.chopTextPrimary)

                            if let street = place.street {
                                Text(verbatim: street)
                                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                                    .foregroundStyle(Color.chopTextSecondary)
                            }
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.06))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.chopCanvas)
            .disabled(isChoosing)
            .overlay {
                if isSearching || isChoosing {
                    ProgressView()
                } else if results.isEmpty && !trimmedQuery.isEmpty {
                    ContentUnavailableView.search(text: trimmedQuery)
                } else if results.isEmpty {
                    ContentUnavailableView(
                        "Where should we deliver?",
                        systemImage: "mappin.and.ellipse",
                        description: Text("Try a hospital, a market, a fuel station or a building riders know.")
                    )
                }
            }
            .navigationTitle("Type a landmark")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Landmark or place")
            .searchFocused($isFieldFocused)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.isShowingLandmarkSearch = false
                    }
                }
            }
        }
        .tint(.chopMandarin)
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .onAppear {
            isFieldFocused = true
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
            let found = await viewModel.searchPlaces(matching: trimmedQuery)
            guard !Task.isCancelled else { return }
            results = found
            isSearching = false
        }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

#Preview {
    @Previewable @Namespace var namespace
    @Previewable @State var viewModel: OnboardingViewModel = {
        let viewModel = OnboardingViewModel(placeService: SampleDeliveryPlaceService())
        viewModel.skip()
        viewModel.advance()
        viewModel.advance()
        return viewModel
    }()

    ZStack {
        OnboardingBackground(style: .ember)
        LocationAskView(viewModel: viewModel, spiceNamespace: namespace)
    }
    .preferredColorScheme(.dark)
}
