//
//  TrackHeroView.swift
//  Chopnow
//

import SwiftUI
import MapKit
import CoreLocation

/// O4 hero · "Pay with MoMo. Spice watches the road." A tilted, close-up map of Kampala
/// follows a 3D delivery scooter as it rides from the pickup to the drop-off.
struct TrackHeroView: View {
    let spiceNamespace: Namespace.ID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cameraPosition: MapCameraPosition = .camera(Self.camera(at: Self.route.sample(at: 0), cameraHeading: Self.route.sample(at: 0).heading - Self.viewingAngle))
    /// How far the scooter is turned relative to the camera, in radians.
    @State private var scooterYaw = Self.viewingAngle * .pi / 180
    /// How far the scooter leans into the current bend, in radians.
    @State private var scooterLean = 0.0
    @State private var isMapVisible = true
    @State private var showsRider = false
    @State private var showsBanner = false

    private static let route = DeliveryRoute.introDemo
    private static let cardSize = CGSize(width: 370, height: 400)

    /// The map's tilt away from straight down, in degrees.
    private static let mapPitch = 58.0
    /// The camera sits this many degrees to one side of the scooter's direction of travel,
    /// so the scooter is seen at three-quarters rather than squarely from behind.
    private static let viewingAngle = 30.0
    /// Seconds for one trip along the route.
    private static let rideDuration = 24.0

    var body: some View {
        ZStack {
            map
                .opacity(isMapVisible ? 1 : 0)

            rider

            banner
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(16)
        }
        .frame(width: Self.cardSize.width, height: Self.cardSize.height)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(.white.opacity(0.1), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.4), radius: 24, y: 12)
        .frame(width: 402, height: 440)
        .onAppear {
            withAnimation(.spring(duration: 0.7, bounce: 0.35).delay(0.3)) {
                showsRider = true
            }
            withAnimation(.spring(duration: 0.7, bounce: 0.25).delay(1.1)) {
                showsBanner = true
            }
        }
        .task {
            await runRide()
        }
    }

    // MARK: - Map

    private var map: some View {
        // The map is a moving backdrop, so all interaction is switched off.
        Map(position: $cameraPosition, interactionModes: []) {
            // Round caps on near-zero dashes draw the route as a row of dots.
            MapPolyline(coordinates: Self.route.coordinates)
                .stroke(
                    Color.chopMandarinLight,
                    style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [0.1, 13])
                )

            // Annotation titles are for VoiceOver only; the pins need no visible caption.
            if let start = Self.route.start {
                Annotation("Pickup", coordinate: start, anchor: .bottom) {
                    MapPin()
                }
                .annotationTitles(.hidden)
            }
            if let destination = Self.route.destination {
                Annotation("Drop-off", coordinate: destination, anchor: .bottom) {
                    MapPin()
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.hybrid(elevation: .flat, pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        .overlay(Color.black.opacity(0.28))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// A close, tilted camera centred on the rider.
    private static func camera(at sample: DeliveryRoute.Sample, cameraHeading: Double) -> MapCamera {
        MapCamera(
            centerCoordinate: sample.coordinate,
            distance: 330,
            heading: cameraHeading,
            pitch: mapPitch
        )
    }

    // MARK: - Rider

    /// The scooter stays at the centre of the card while the map moves underneath it.
    private var rider: some View {
        let center = CGPoint(x: Self.cardSize.width / 2, y: Self.cardSize.height / 2)

        return ZStack {
            // A live-location pulse and a soft shadow on the road under the wheels.
            Ellipse()
                .stroke(Color.chopMandarin, lineWidth: 2)
                .frame(width: 64, height: 34)
                .phaseAnimator([false, true]) { content, isExpanded in
                    content
                        .scaleEffect(isExpanded ? 2.3 : 1)
                        .opacity(isExpanded ? 0 : 0.85)
                } animation: { isExpanded in
                    isExpanded ? .easeOut(duration: 1.6) : .linear(duration: 0.01)
                }
                .position(center)

            Ellipse()
                .fill(.black.opacity(0.45))
                .frame(width: 58, height: 26)
                .blur(radius: 6)
                .position(center)

            // The camera aims above the wheels, so lift the view until the wheels meet the road.
            DeliveryScooterView(
                yaw: scooterYaw,
                lean: scooterLean,
                cameraElevation: 90 - Self.mapPitch
            )
            .frame(width: 180, height: 180)
            .position(x: center.x, y: center.y - 22)

            Text("Brian · 12 min")
                .font(.jakarta(.medium, size: 13, relativeTo: .footnote))
                .foregroundStyle(Color.chopTextPrimary)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Color(hex: 0x1C1614).opacity(0.92), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 1)
                }
                .fixedSize()
                .position(x: center.x + 96, y: center.y + 22)
        }
        .opacity(showsRider ? 1 : 0)
        .scaleEffect(showsRider ? 1 : 0.6)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your rider Brian is 12 minutes away")
    }

    // MARK: - Messages

    private var banner: some View {
        HStack(spacing: 10) {
            SpiceBadge(size: 26)
                .matchedGeometryEffect(id: SpiceGeometryID.spice, in: spiceNamespace)

            Text("Traffic on Binaisa Rd. I’ve rerouted Brian via Dwaliro Rd.")
                .font(.jakarta(.regular, size: 14.5, relativeTo: .subheadline))
                .foregroundStyle(Color.chopTextPrimary)
                .lineSpacing(1)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, 10)
        .padding(.trailing, 14)
        .padding(.vertical, 8)
        .background(Color(hex: 0x1E1512).opacity(0.9), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.chopMandarin.opacity(0.4), lineWidth: 1)
        }
        .opacity(showsBanner ? 1 : 0)
        .offset(y: showsBanner ? 0 : -24)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Ride

    /// Rides the route from pickup to drop-off, pauses, then starts again, for as long as
    /// the page is on screen.
    private func runRide() async {
        guard !reduceMotion else {
            // Hold a still frame part-way along the route.
            place(at: 0.45, cameraHeading: Self.route.sample(at: 0.45).heading - Self.viewingAngle, lean: 0)
            return
        }

        do {
            while true {
                let startDate = Date.now
                var lastDate = startDate
                // Start with the camera already in its viewing position.
                var followHeading = Self.route.sample(at: 0).heading
                var fraction = 0.0

                place(at: 0, cameraHeading: followHeading - Self.viewingAngle, lean: 0)
                withAnimation(.easeInOut(duration: 0.45)) {
                    isMapVisible = true
                }

                while fraction < 1 {
                    try await Task.sleep(for: .milliseconds(16))

                    let now = Date.now
                    let elapsed = now.timeIntervalSince(startDate)
                    let step = now.timeIntervalSince(lastDate)
                    lastDate = now

                    // Pull away gently and slow down on arrival.
                    let linear = min(elapsed / Self.rideDuration, 1)
                    fraction = linear * linear * (3 - 2 * linear)
                    let sample = Self.route.sample(at: fraction)

                    // The camera swings round behind the scooter a moment after it turns…
                    let turn = Self.shortestAngle(from: followHeading, to: sample.heading)
                    followHeading += turn * (1 - exp(-step * 2.5))
                    // …and drifts slowly from side to side, showing the scooter in the round.
                    let drift = 9 * sin(elapsed * 0.5)

                    place(
                        at: fraction,
                        cameraHeading: followHeading - Self.viewingAngle + drift,
                        // Lean into the bend in proportion to how sharply the road is turning.
                        lean: min(max(turn * 0.03, -0.35), 0.35)
                    )
                }

                try await Task.sleep(for: .seconds(2))
                withAnimation(.easeInOut(duration: 0.4)) {
                    isMapVisible = false
                }
                try await Task.sleep(for: .seconds(0.45))
            }
        } catch {
            // The page was dismissed; stop riding.
        }
    }

    /// Moves the map camera to the rider's position and turns the scooter to match.
    private func place(at fraction: Double, cameraHeading: Double, lean: Double) {
        let sample = Self.route.sample(at: fraction)
        cameraPosition = .camera(Self.camera(at: sample, cameraHeading: cameraHeading))
        // On screen, the scooter is turned by however far the camera sits off its heading.
        scooterYaw = Self.shortestAngle(from: cameraHeading, to: sample.heading) * .pi / 180
        scooterLean = lean
    }

    /// The signed turn, in degrees between -180 and 180, that takes one heading to another.
    private static func shortestAngle(from: Double, to: Double) -> Double {
        var delta = (to - from).truncatingRemainder(dividingBy: 360)
        if delta > 180 { delta -= 360 }
        if delta < -180 { delta += 360 }
        return delta
    }
}

/// A mandarin teardrop map pin whose point sits at the bottom centre of its frame.
private struct MapPin: View {
    var body: some View {
        MapPinShape()
            .fill(LinearGradient(colors: [.chopMandarinLight, .chopMandarinDeep], startPoint: .top, endPoint: .bottom))
            .overlay {
                MapPinShape().stroke(.white.opacity(0.9), lineWidth: 1.5)
            }
            .overlay(alignment: .top) {
                Circle()
                    .strokeBorder(.white, lineWidth: 3)
                    .frame(width: 15, height: 15)
                    .padding(.top, 10)
            }
            .frame(width: 36, height: 46)
            .shadow(color: .black.opacity(0.4), radius: 5, y: 3)
    }
}

private struct MapPinShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = rect.width / 2
        let center = CGPoint(x: rect.midX, y: rect.minY + radius)
        let tip = CGPoint(x: rect.midX, y: rect.maxY)

        var path = Path()
        // Round head, then two curves that meet at the tip.
        path.addArc(center: center, radius: radius, startAngle: .degrees(150), endAngle: .degrees(30), clockwise: false)
        path.addQuadCurve(to: tip, control: CGPoint(x: rect.midX + radius * 0.45, y: rect.maxY - radius * 0.55))
        path.addQuadCurve(
            to: CGPoint(x: center.x - radius * cos(.pi / 6), y: center.y + radius * sin(.pi / 6)),
            control: CGPoint(x: rect.midX - radius * 0.45, y: rect.maxY - radius * 0.55)
        )
        path.closeSubpath()
        return path
    }
}

#Preview {
    @Previewable @Namespace var namespace

    ZStack {
        OnboardingBackground(style: .ember)
        TrackHeroView(spiceNamespace: namespace)
    }
}
