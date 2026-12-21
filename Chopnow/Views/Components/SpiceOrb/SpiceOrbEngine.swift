//
//  SpiceOrbEngine.swift
//  Chopnow
//

import SwiftUI
import UIKit

/// Colours for the spark orb.
struct SpiceOrbPalette {
    /// Spark colours. Each spark keeps one of these for its lifetime.
    var sparks: [Color]
    /// The soft glow behind the sparks.
    var halo: Color
    /// The glow at the centre while Spice is thinking.
    var core: Color
    /// Gradient stops for the Chopnow mark shown in the done state.
    var mark: [Color]
    /// Peak opacity of the halo.
    var haloStrength: Double

    /// Mandarin, golden and rust sparks for dark surfaces.
    static let ember = SpiceOrbPalette(
        sparks: [.chopMandarin, .chopMandarinDeep, .chopGolden, Color(hex: 0xC4420F), Color(hex: 0xFF8F66)],
        halo: Color(hex: 0xFF5A1F),
        core: .chopGolden,
        mark: [Color(hex: 0xFFA21F), .chopMandarinDeep],
        haloStrength: 0.5
    )

    /// White sparks for the mandarin splash background.
    static let light = SpiceOrbPalette(
        sparks: [.white, .white.opacity(0.85), Color(hex: 0xFFE7D2), .white.opacity(0.7), Color(hex: 0xFFF4EA)],
        halo: .white,
        core: .white,
        mark: [.white, .white],
        haloStrength: 0.2
    )
}

/// Points sampled from inside the Chopnow mark, used as gathering targets for sparks.
enum SpiceMarkGeometry {
    /// Positions in the range -1...1 on both axes, with y increasing downward.
    static let points: [SIMD2<Double>] = samplePoints(grid: 72)

    private static func samplePoints(grid: Int) -> [SIMD2<Double>] {
        guard
            let image = UIImage(resource: .spiceMark).cgImage,
            let context = CGContext(
                data: nil,
                width: grid,
                height: grid,
                bitsPerComponent: 8,
                bytesPerRow: grid * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        else { return [] }

        context.draw(image, in: CGRect(x: 0, y: 0, width: grid, height: grid))
        guard let data = context.data else { return [] }
        let pixels = data.bindMemory(to: UInt8.self, capacity: grid * grid * 4)

        var points: [SIMD2<Double>] = []
        for row in 0..<grid {
            for column in 0..<grid {
                // The alpha channel says whether this cell is inside the mark.
                let alpha = pixels[(row * grid + column) * 4 + 3]
                guard alpha > 140 else { continue }
                let x = (Double(column) + 0.5) / Double(grid) * 2 - 1
                let y = (Double(row) + 0.5) / Double(grid) * 2 - 1
                points.append(SIMD2(x, y))
            }
        }
        return points
    }
}

/// Simulates the sparks of the Spice orb.
///
/// Every spark is pulled toward a target by its own spring. Each orb state defines where the
/// targets are (a rotating shell, a wide scatter, a tight swirl, the logo mark), so changing state
/// makes the sparks fly from one formation to the next instead of cross-fading.
///
/// Distances are in orb units: the view is four units wide, so a radius of 2 touches its edge.
final class SpiceOrbEngine {
    private enum Role {
        /// Always visible; forms part of the mark in the done state.
        case core
        /// Always visible; keeps orbiting outside the mark in the done state.
        case outer
        /// Only visible while the mark is forming, to fill in its shape.
        case fill
    }

    private struct Spark {
        let role: Role
        /// A random point on the unit sphere.
        let direction: SIMD3<Double>
        /// 0...1, how far from the centre this spark sits in scattered formations.
        let radial: Double
        let phase: Double
        /// Radius in orb units.
        let size: Double
        let colorIndex: Int
        let stiffness: Double
        /// Where this spark sits when the sparks form the mark.
        let markPoint: SIMD2<Double>

        var position: SIMD2<Double>
        var velocity: SIMD2<Double> = .zero
        /// -1 (far side of the orb) to 1 (near side). Scales size and opacity.
        var depth = 0.0
        var opacity = 0.0
    }

    private struct Target {
        var position: SIMD2<Double>
        var depth: Double
        var opacity: Double
    }

    /// Half the width of the mark, in orb units. `SpiceOrbView` sizes the mark image to match.
    static let markHalfSize = 0.66

    private var sparks: [Spark] = []
    private var sparkCount = 0
    private var lastDate: Date?
    private var time = 0.0
    private var state: SpiceOrbState = .idle
    private var timeInState = 0.0

    private var haloRadius = 0.6
    private var haloOpacity = 0.0
    /// 0 = mandarin halo, 1 = warm golden core (thinking).
    private var warmth = 0.0

    // MARK: - Simulation

    /// Steps the simulation forward to `date`.
    func advance(to date: Date, state newState: SpiceOrbState, sparkCount count: Int, reduceMotion: Bool) {
        if count != sparkCount {
            buildSparks(count: count)
        }

        // Clamp the step so a paused or backgrounded timeline does not fling the sparks.
        let elapsed = lastDate.map { date.timeIntervalSince($0) } ?? 0
        let step = min(max(elapsed, 0), 1.0 / 20.0)
        lastDate = date

        if newState != state {
            state = newState
            timeInState = 0
        }
        timeInState += step
        // With Reduce Motion the formations hold still; only the halo breathes.
        if !reduceMotion {
            time += step
        }

        let blend = 1 - exp(-step * 5)
        let halo = haloTarget(reduceMotion: reduceMotion)
        haloRadius += (halo.radius - haloRadius) * blend
        haloOpacity += (halo.opacity - haloOpacity) * blend
        warmth += ((state == .thinking ? 1 : 0) - warmth) * blend

        let opacityBlend = 1 - exp(-step * 7)
        for index in sparks.indices {
            let target = target(for: sparks[index])

            if reduceMotion {
                // No flight between formations: sparks cross-fade in place.
                sparks[index].position = target.position
                sparks[index].velocity = .zero
            } else {
                // Slightly under-damped spring toward the target.
                let stiffness = sparks[index].stiffness
                let damping = 2 * stiffness.squareRoot() * 0.74
                let acceleration = (target.position - sparks[index].position) * stiffness
                    - sparks[index].velocity * damping
                sparks[index].velocity += acceleration * step
                sparks[index].position += sparks[index].velocity * step
            }
            sparks[index].depth += (target.depth - sparks[index].depth) * blend
            sparks[index].opacity += (target.opacity - sparks[index].opacity) * opacityBlend
        }
    }

    private func haloTarget(reduceMotion: Bool) -> (radius: Double, opacity: Double) {
        let breath = sin(timeInState * 1.6)
        switch state {
        case .idle:
            return (1.1 + 0.04 * breath, 0.72)
        case .listening:
            return (1.85 + 0.08 * micLevel, 1)
        case .thinking:
            return (1.0 + 0.05 * breath, 1)
        case .speaking:
            return (1.6 + 0.16 * sin(timeInState * 5), 0.95)
        case .done:
            return (1.3 + 0.04 * breath, 0.8)
        }
    }

    /// A stand-in for the microphone level while listening: two slow waves beating against each other.
    private var micLevel: Double {
        0.5 + 0.5 * sin(time * 3.1) * sin(time * 1.3 + 1)
    }

    private func target(for spark: Spark) -> Target {
        switch state {
        case .idle:
            // Compact hollow sphere, one turn every 12 seconds.
            let point = rotate(spark.direction, yaw: time * .pi * 2 / 12) * 0.62
            return Target(position: SIMD2(point.x, point.y), depth: point.z / 0.62, opacity: visibleOpacity(spark))

        case .listening:
            // Sparks scatter through a wide volume and swell with the mic level.
            let radius = (0.3 + 0.95 * spark.radial) * (1 + 0.14 * micLevel)
            let point = rotate(spark.direction, yaw: time * .pi * 2 / 9) * radius
            let wobble = SIMD2(sin(time * 2.3 + spark.phase), cos(time * 1.9 + spark.phase * 1.7)) * 0.05
            return Target(position: SIMD2(point.x, point.y) + wobble, depth: point.z / 1.25, opacity: visibleOpacity(spark))

        case .thinking:
            // Sparks gather tight and swirl quickly around the core.
            let radius = 0.16 + 0.36 * spark.radial
            let point = rotate(spark.direction, yaw: time * .pi * 2 / 2.4 + spark.phase * 0.2) * radius
            return Target(position: SIMD2(point.x, point.y), depth: point.z / 0.52, opacity: visibleOpacity(spark))

        case .speaking:
            // A ring-shaped ripple travels outward through the scatter.
            let base = 0.25 + 0.8 * spark.radial
            let radius = base * (1 + 0.12 * sin(time * 5 - base * 7))
            let point = rotate(spark.direction, yaw: time * .pi * 2 / 10) * radius
            return Target(position: SIMD2(point.x, point.y), depth: point.z / 1.05, opacity: visibleOpacity(spark))

        case .done:
            if spark.role == .outer {
                // A few sparks keep drifting around the finished mark.
                let radius = 0.95 + 0.4 * spark.radial
                let point = rotate(spark.direction, yaw: time * .pi * 2 / 14) * radius
                return Target(position: SIMD2(point.x, point.y), depth: point.z / 1.35, opacity: 0.6)
            }
            // The rest settle onto the mark, then hand over to the mark image as it fades in.
            let isForming = timeInState < 0.7
            return Target(
                position: spark.markPoint * Self.markHalfSize,
                depth: 0.4,
                opacity: isForming ? 1 : 0
            )
        }
    }

    private func visibleOpacity(_ spark: Spark) -> Double {
        spark.role == .fill ? 0 : 1
    }

    /// Spins a point around the vertical axis, then tips the axis toward the viewer.
    private func rotate(_ vector: SIMD3<Double>, yaw: Double) -> SIMD3<Double> {
        let cosYaw = cos(yaw), sinYaw = sin(yaw)
        let x = vector.x * cosYaw + vector.z * sinYaw
        let z = -vector.x * sinYaw + vector.z * cosYaw

        let tilt = 0.38
        let cosTilt = cos(tilt), sinTilt = sin(tilt)
        return SIMD3(x, vector.y * cosTilt - z * sinTilt, vector.y * sinTilt + z * cosTilt)
    }

    // MARK: - Setup

    private func buildSparks(count: Int) {
        sparkCount = count
        var generator = SeededGenerator(seed: 0xC0FFEE)

        // Shuffle the mark's sample points so sparks spread evenly over its shape.
        var markPoints = SpiceMarkGeometry.points
        markPoints.shuffle(using: &generator)

        // Extra sparks that only appear to fill in the mark's shape.
        let fillCount = markPoints.isEmpty ? 0 : count * 2
        let total = count + fillCount

        sparks = (0..<total).map { index in
            let role: Role
            if index >= count {
                role = .fill
            } else if index % 5 == 0 {
                role = .outer
            } else {
                role = .core
            }

            // Uniform random direction on the sphere.
            let z = Double.random(in: -1...1, using: &generator)
            let angle = Double.random(in: 0..<(2 * .pi), using: &generator)
            let ring = (1 - z * z).squareRoot()
            let direction = SIMD3(ring * cos(angle), ring * sin(angle), z)

            // Mostly small sparks with a few large ones.
            let sizeRoll = Double.random(in: 0...1, using: &generator)
            let size = role == .fill ? 0.026 : 0.022 + 0.05 * sizeRoll * sizeRoll

            let markPoint: SIMD2<Double>
            if markPoints.isEmpty {
                markPoint = SIMD2(direction.x, direction.y) * 0.8
            } else {
                markPoint = markPoints[index % markPoints.count]
            }

            return Spark(
                role: role,
                direction: direction,
                // Cube root spreads sparks evenly through a volume instead of bunching at the centre.
                radial: cbrt(Double.random(in: 0.05...1, using: &generator)),
                phase: Double.random(in: 0..<(2 * .pi), using: &generator),
                size: size,
                colorIndex: Int.random(in: 0..<5, using: &generator),
                stiffness: Double.random(in: 30...70, using: &generator),
                markPoint: markPoint,
                // Start far out and invisible so the sparks gather in when the orb first appears.
                position: SIMD2(direction.x, direction.y) * 2.4
            )
        }
    }

    // MARK: - Drawing

    /// - Parameter sparkScale: Multiplies spark sizes. Small orbs use a value above 1 so sparks stay visible.
    func draw(in context: inout GraphicsContext, size: CGSize, palette: SpiceOrbPalette, sparkScale: Double = 1) {
        let unit = min(size.width, size.height) / 4
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        // Halo
        let haloPoints = haloRadius * unit
        let haloAlpha = haloOpacity * palette.haloStrength * (1 - 0.55 * warmth)
        if haloAlpha > 0.005 {
            let gradient = Gradient(stops: [
                .init(color: palette.halo.opacity(haloAlpha), location: 0),
                .init(color: palette.halo.opacity(haloAlpha * 0.5), location: 0.5),
                .init(color: palette.halo.opacity(0), location: 1)
            ])
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - haloPoints, y: center.y - haloPoints, width: haloPoints * 2, height: haloPoints * 2)),
                with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: haloPoints)
            )
        }

        // Warm core while thinking
        if warmth > 0.01 {
            let coreRadius = 0.95 * unit
            let coreAlpha = warmth * min(1, palette.haloStrength * 1.5)
            let gradient = Gradient(stops: [
                .init(color: palette.core.opacity(coreAlpha), location: 0),
                .init(color: palette.core.opacity(coreAlpha * 0.4), location: 0.5),
                .init(color: palette.core.opacity(0), location: 1)
            ])
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - coreRadius, y: center.y - coreRadius, width: coreRadius * 2, height: coreRadius * 2)),
                with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: coreRadius)
            )
        }

        // Sparks
        let colors = palette.sparks
        guard !colors.isEmpty else { return }
        for spark in sparks where spark.opacity > 0.01 {
            // Sparks on the far side of the orb are smaller and dimmer.
            let nearness = (min(max(spark.depth, -1), 1) + 1) / 2
            let radius = spark.size * sparkScale * unit * (0.75 + 0.25 * nearness)
            let alpha = spark.opacity * (0.5 + 0.5 * nearness)
            let x = center.x + spark.position.x * unit
            let y = center.y + spark.position.y * unit
            context.fill(
                Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                with: .color(colors[spark.colorIndex % colors.count].opacity(alpha))
            )
        }
    }
}

/// A small deterministic random number generator, so the orb looks the same on every launch.
private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        // SplitMix64
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
