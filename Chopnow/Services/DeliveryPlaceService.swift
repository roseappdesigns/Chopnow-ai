//
//  DeliveryPlaceService.swift
//  Chopnow
//

import Foundation
import CoreLocation
import MapKit

/// Finds places an order can be delivered to.
protocol DeliveryPlaceFinding {
    /// Asks for permission if needed, then returns the place the person is at.
    /// Returns nil if permission is refused or the location cannot be found.
    func currentPlace() async -> DeliveryPlace?

    /// Places whose name matches what the person typed, without their landmarks.
    func places(matching query: String) async -> [DeliveryPlace]

    /// The same place with the landmarks riders know nearby filled in.
    func addingLandmarks(to place: DeliveryPlace) async -> DeliveryPlace

    /// The person's location as it changes, for as long as the stream is read. Yields nothing
    /// until they have allowed location access.
    func locationUpdates() -> AsyncStream<CLLocation>
}

/// Finds delivery places with Core Location and Apple Maps.
struct LiveDeliveryPlaceService: DeliveryPlaceFinding {
    /// Central Kampala, used to rank typed searches before the person's location is known.
    private static let kampala = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 0.3163, longitude: 32.5822),
        latitudinalMeters: 30_000,
        longitudinalMeters: 30_000
    )

    /// Stop waiting for a location fix after this many seconds.
    private static let locationTimeout = 12.0

    func currentPlace() async -> DeliveryPlace? {
        guard let location = await currentLocation() else { return nil }

        // Name the spot. If Maps cannot, still deliver to the coordinate itself.
        let item = try? await MKReverseGeocodingRequest(location: location)?.mapItems.first
        let name = item?.name ?? String(localized: "Your current location")
        let place = DeliveryPlace(
            name: name,
            shortName: name,
            area: nil,
            street: item?.address?.shortAddress,
            accuracy: location.horizontalAccuracy,
            coordinate: location.coordinate,
            landmarks: []
        )
        return await addingLandmarks(to: place)
    }

    func places(matching query: String) async -> [DeliveryPlace] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let request = MKLocalSearch.Request(naturalLanguageQuery: trimmed, region: Self.kampala)
        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }

        return response.mapItems.prefix(8).compactMap { item in
            guard let name = item.name else { return nil }
            return DeliveryPlace(
                name: name,
                shortName: name,
                area: nil,
                street: item.address?.shortAddress,
                accuracy: nil,
                coordinate: item.location.coordinate,
                landmarks: []
            )
        }
    }

    func addingLandmarks(to place: DeliveryPlace) async -> DeliveryPlace {
        let request = MKLocalPointsOfInterestRequest(center: place.coordinate, radius: 250)
        // Only the kinds of place a rider is likely to know by name.
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [
            .gasStation, .hospital, .pharmacy, .bank, .police, .fireStation, .postOffice,
            .school, .university, .library, .hotel, .foodMarket, .store, .restaurant,
            .publicTransport, .stadium, .park
        ])
        guard let response = try? await MKLocalSearch(request: request).start() else { return place }

        let center = CLLocation(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude)
        // Nearest first, leaving out the place itself.
        let names = response.mapItems
            .sorted { $0.location.distance(from: center) < $1.location.distance(from: center) }
            .compactMap(\.name)
            .filter { $0 != place.name }

        var result = place
        var seen: Set<String> = []
        result.landmarks = names
            .filter { seen.insert($0).inserted }
            .prefix(3)
            .map { DeliveryPlace.Landmark(name: $0) }
        return result
    }

    func locationUpdates() -> AsyncStream<CLLocation> {
        AsyncStream { continuation in
            let task = Task {
                // The session keeps "while using the app" access active while tracking.
                let session = CLServiceSession(authorization: .whenInUse)
                defer { session.invalidate() }
                do {
                    for try await update in CLLocationUpdate.liveUpdates() {
                        if let location = update.location {
                            continuation.yield(location)
                        }
                    }
                } catch {
                    // Location services stopped; end the stream.
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    // MARK: - Location

    /// Waits for one location fix. The session shows the system permission alert if needed.
    private func currentLocation() async -> CLLocation? {
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }

        // Race the location stream against a clock, because the stream can stay silent
        // for ever when the device has no fix to give.
        return await withTaskGroup(of: CLLocation?.self) { group in
            group.addTask { await Self.firstLocation() }
            group.addTask {
                await Self.waitForTimeout()
                return nil
            }
            let winner = await group.next() ?? nil
            group.cancelAll()
            return winner
        }
    }

    /// The first fix the device reports, or nil if permission is refused.
    private static func firstLocation() async -> CLLocation? {
        do {
            for try await update in CLLocationUpdate.liveUpdates() {
                // While the permission alert is still up, a "denied" flag only means "not yet".
                let isUndecided = CLLocationManager().authorizationStatus == .notDetermined
                if !isUndecided, update.authorizationDenied || update.authorizationDeniedGlobally {
                    return nil
                }
                if let location = update.location {
                    return location
                }
            }
        } catch {
            return nil
        }
        return nil
    }

    /// Returns once `locationTimeout` seconds have passed since permission was settled.
    private static func waitForTimeout() async {
        let manager = CLLocationManager()
        var waitingSince = Date.now
        while !Task.isCancelled {
            // The person is still reading the permission alert; do not count that time.
            if manager.authorizationStatus == .notDetermined {
                waitingSince = .now
            }
            if Date.now.timeIntervalSince(waitingSince) > locationTimeout {
                return
            }
            try? await Task.sleep(for: .milliseconds(400))
        }
    }
}

/// Returns the sample place straight away. Used for previews.
struct SampleDeliveryPlaceService: DeliveryPlaceFinding {
    func currentPlace() async -> DeliveryPlace? { .sample }
    func places(matching query: String) async -> [DeliveryPlace] { [.sample] }
    func addingLandmarks(to place: DeliveryPlace) async -> DeliveryPlace { place }

    func locationUpdates() -> AsyncStream<CLLocation> {
        AsyncStream { continuation in
            let coordinate = DeliveryPlace.sample.coordinate
            continuation.yield(CLLocation(
                coordinate: coordinate,
                altitude: 0,
                horizontalAccuracy: 20,
                verticalAccuracy: -1,
                timestamp: .now
            ))
            continuation.finish()
        }
    }
}
