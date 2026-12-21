//
//  DeliveryRoute.swift
//  Chopnow
//

import Foundation
import CoreLocation

/// A path a rider follows, with helpers to find where the rider is part-way along it.
struct DeliveryRoute {
    /// A rider's position and direction of travel at one moment.
    struct Sample {
        let coordinate: CLLocationCoordinate2D
        /// Compass direction of travel in degrees, clockwise from north.
        let heading: Double
    }

    let coordinates: [CLLocationCoordinate2D]

    /// Distance in metres from the start to each coordinate.
    private let cumulativeDistances: [Double]

    var length: Double {
        cumulativeDistances.last ?? 0
    }

    var start: CLLocationCoordinate2D? { coordinates.first }
    var destination: CLLocationCoordinate2D? { coordinates.last }

    init(coordinates: [CLLocationCoordinate2D]) {
        self.coordinates = coordinates

        var distances: [Double] = []
        var total = 0.0
        for (index, coordinate) in coordinates.enumerated() {
            if index > 0 {
                total += Self.distance(from: coordinates[index - 1], to: coordinate)
            }
            distances.append(total)
        }
        cumulativeDistances = distances
    }

    /// The rider's position and heading after covering `fraction` (0...1) of the route.
    func sample(at fraction: Double) -> Sample {
        let target = min(max(fraction, 0), 1) * length
        let coordinate = coordinate(atDistance: target)

        // Look a little way ahead and behind so the heading turns smoothly through corners.
        let behind = self.coordinate(atDistance: max(target - 12, 0))
        let ahead = self.coordinate(atDistance: min(target + 12, length))
        return Sample(coordinate: coordinate, heading: Self.bearing(from: behind, to: ahead))
    }

    private func coordinate(atDistance target: Double) -> CLLocationCoordinate2D {
        guard let first = coordinates.first else {
            return CLLocationCoordinate2D(latitude: 0, longitude: 0)
        }
        guard coordinates.count > 1, target > 0 else { return first }

        // Find the segment that contains the target distance and interpolate within it.
        for index in 1..<coordinates.count where cumulativeDistances[index] >= target {
            let segmentStart = cumulativeDistances[index - 1]
            let segmentLength = cumulativeDistances[index] - segmentStart
            let progress = segmentLength > 0 ? (target - segmentStart) / segmentLength : 0
            let from = coordinates[index - 1]
            let to = coordinates[index]
            return CLLocationCoordinate2D(
                latitude: from.latitude + (to.latitude - from.latitude) * progress,
                longitude: from.longitude + (to.longitude - from.longitude) * progress
            )
        }
        return coordinates[coordinates.count - 1]
    }

    // MARK: - Geometry

    // Routes are a few hundred metres long, so treating the ground as flat is accurate enough.
    private static let metresPerDegreeLatitude = 110_574.0

    private static func metresPerDegreeLongitude(atLatitude latitude: Double) -> Double {
        111_320.0 * cos(latitude * .pi / 180)
    }

    private static func distance(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let north = (to.latitude - from.latitude) * metresPerDegreeLatitude
        let east = (to.longitude - from.longitude) * metresPerDegreeLongitude(atLatitude: from.latitude)
        return (north * north + east * east).squareRoot()
    }

    private static func bearing(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let north = (to.latitude - from.latitude) * metresPerDegreeLatitude
        let east = (to.longitude - from.longitude) * metresPerDegreeLongitude(atLatitude: from.latitude)
        return atan2(east, north) * 180 / .pi
    }
}

extension DeliveryRoute {
    /// The sample delivery shown in onboarding: along University Road in Kampala, from the
    /// Makerere main gate up to the roundabout by Link Road. Traced by hand from the map.
    static let introDemo = DeliveryRoute(coordinates: [
        CLLocationCoordinate2D(latitude: 0.32930, longitude: 32.57107),
        CLLocationCoordinate2D(latitude: 0.32980, longitude: 32.57085),
        CLLocationCoordinate2D(latitude: 0.33020, longitude: 32.57064),
        CLLocationCoordinate2D(latitude: 0.33086, longitude: 32.57030),
        CLLocationCoordinate2D(latitude: 0.33141, longitude: 32.56992),
        CLLocationCoordinate2D(latitude: 0.33185, longitude: 32.56955),
        CLLocationCoordinate2D(latitude: 0.33225, longitude: 32.56912),
        CLLocationCoordinate2D(latitude: 0.33291, longitude: 32.56843),
        CLLocationCoordinate2D(latitude: 0.33351, longitude: 32.56781),
        CLLocationCoordinate2D(latitude: 0.33418, longitude: 32.56719),
        CLLocationCoordinate2D(latitude: 0.33476, longitude: 32.56672)
    ])
}
