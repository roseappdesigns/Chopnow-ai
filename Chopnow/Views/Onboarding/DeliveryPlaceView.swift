//
//  DeliveryPlaceView.swift
//  Chopnow
//

import SwiftUI
import MapKit
import CoreLocation

/// O9 · "Spice found you near…" Confirms where to deliver and which landmark the rider should aim for.
struct DeliveryPlaceView: View {
    let viewModel: OnboardingViewModel
    let place: DeliveryPlace
    let spiceNamespace: Namespace.ID

    @State private var hasAppeared = false
    @State private var cameraPosition: MapCameraPosition

    init(viewModel: OnboardingViewModel, place: DeliveryPlace, spiceNamespace: Namespace.ID) {
        self.viewModel = viewModel
        self.place = place
        self.spiceNamespace = spiceNamespace
        // Start high above the place; the camera drops in when the screen appears.
        _cameraPosition = State(initialValue: .camera(Self.camera(over: place, distance: 5200)))
    }

    var body: some View {
        ZStack(alignment: .top) {
            // A map does not draw behind the status bar; it fills that space with a blurred
            // copy of itself, which shows as a hard-edged strip. Clip that away and let the
            // dark canvas fill the space instead.
            Color.chopCanvas
                .ignoresSafeArea()

            map
                .clipped()

            // Fade the map in from the canvas, and keep the back and skip buttons readable.
            LinearGradient(
                stops: [
                    .init(color: Color.chopCanvas, location: 0),
                    .init(color: Color.chopCanvas.opacity(0.6), location: 0.35),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 170)
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                QuestionTopBar(viewModel: viewModel)
                    .padding(.horizontal, 16)

                Spacer(minLength: 0)

                sheet
            }
        }
        .onAppear {
            hasAppeared = true
            withAnimation(.easeInOut(duration: 1.6)) {
                cameraPosition = .camera(Self.camera(over: place, distance: 1700))
            }
        }
        .sensoryFeedback(.selection, trigger: viewModel.selectedLandmark)
    }

    // MARK: - Map

    private var map: some View {
        Map(position: $cameraPosition, interactionModes: [.pan, .zoom]) {
            // Where the person is right now, and how sure the fix is, drawn to scale on the
            // ground. Both follow them as they move.
            if let location = viewModel.userLocation {
                MapCircle(center: location.coordinate, radius: max(location.horizontalAccuracy, 15))
                    .foregroundStyle(Color.chopMandarin.opacity(0.25))
                    .stroke(Color.chopMandarin.opacity(0.6), lineWidth: 1)

                Annotation("Your location", coordinate: location.coordinate) {
                    LiveLocationDot()
                }
                .annotationTitles(.hidden)
            }

            Annotation("Deliver here", coordinate: place.coordinate, anchor: .bottom) {
                DeliverHerePin()
            }
            .annotationTitles(.hidden)
        }
        // The same dimmed satellite map as the other onboarding screens.
        .mapStyle(.hybrid(elevation: .flat))
        .mapControlVisibility(.hidden)
        // Treat the area behind the sheet as covered: the pin centres in the visible part
        // of the map, and the Maps logo and legal link stay in view.
        .safeAreaPadding(.bottom, Self.sheetAllowance)
        .overlay {
            Color.black.opacity(0.3)
                .allowsHitTesting(false)
        }
    }

    /// Roughly how much of the map the sheet covers.
    private static let sheetAllowance: CGFloat = 270

    private static func camera(over place: DeliveryPlace, distance: Double) -> MapCamera {
        MapCamera(centerCoordinate: place.coordinate, distance: distance, heading: 0, pitch: 0)
    }

    // MARK: - Sheet

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(.white.opacity(0.3))
                .frame(width: 36, height: 5)
                .padding(.top, 10)
                .accessibilityHidden(true)

            HStack(spacing: 10) {
                SpiceBadge(size: 24)
                    .matchedGeometryEffect(id: SpiceGeometryID.spice, in: spiceNamespace)

                Text(place.accuracy == nil ? "Spice will deliver to" : "Spice found you near")
                    .font(.jakarta(.regular, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
            }
            .padding(.top, 14)

            Text(verbatim: place.name)
                .font(.jakarta(.semibold, size: 21, relativeTo: .title3))
                .foregroundStyle(Color.chopTextPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .padding(.top, 12)

            if let detail {
                Text(verbatim: detail)
                    .font(.jakarta(.regular, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextSecondary)
                    .padding(.top, 8)
            }

            if !place.landmarks.isEmpty {
                Text("Landmarks riders know here")
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
                    .padding(.top, 14)

                landmarkChips
                    .padding(.top, 12)
            }

            PrimaryButton(title: "\(viewModel.deliverButtonTitle)") {
                withAnimation(.smooth(duration: 0.6)) {
                    viewModel.advance()
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 7)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color(hex: 0x1A1210))
                .overlay {
                    // A little of the ember glow in the trailing corner, as on the other screens.
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.clear, Color.chopMandarinDeep.opacity(0.16)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .strokeBorder(.white.opacity(0.1), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.5), radius: 24, y: -6)
                .ignoresSafeArea(edges: .bottom)
        }
        // The sheet slides up from the bottom edge.
        .offset(y: hasAppeared ? 0 : 360)
        .animation(.spring(duration: 0.7, bounce: 0.18).delay(0.35), value: hasAppeared)
    }

    /// The street and how close the fix is, e.g. "Upper Mulago Hill Rd · within 20 m".
    private var detail: String? {
        var parts: [String] = []
        if let street = place.street {
            parts.append(street)
        }
        if let accuracy = place.accuracy {
            let distance = Measurement(value: accuracy.rounded(), unit: UnitLength.meters)
                .formatted(.measurement(width: .abbreviated, usage: .asProvided))
            parts.append(String(localized: "within \(distance)"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var landmarkChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(place.landmarks) { landmark in
                    ChoiceChip(verbatim: landmark.name, isSelected: landmark == viewModel.selectedLandmark) {
                        withAnimation(.spring(duration: 0.35, bounce: 0.3)) {
                            viewModel.select(landmark)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        // Let the chips scroll right to the screen edges.
        .padding(.horizontal, -16)
    }
}

// MARK: - Live location

/// The person's live position: a mandarin dot with a white ring.
private struct LiveLocationDot: View {
    var body: some View {
        Circle()
            .fill(LinearGradient.chopBrand)
            .frame(width: 16, height: 16)
            .overlay {
                Circle().strokeBorder(.white, lineWidth: 3)
            }
            .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
            .accessibilityHidden(true)
    }
}

// MARK: - Pin

/// The mandarin pin with its "Deliver here" label. It drops onto the map and bounces once.
private struct DeliverHerePin: View {
    /// Flipped when the pin appears, which plays the drop once.
    @State private var hasLanded = false

    private struct Drop {
        var offset = -160.0
        var stretch = 1.0
        var opacity = 0.0
    }

    var body: some View {
        KeyframeAnimator(initialValue: Drop(), trigger: hasLanded) { drop in
            VStack(spacing: 6) {
                Text("Deliver here")
                    .font(.jakarta(.medium, size: 12, relativeTo: .caption))
                    .foregroundStyle(Color.chopTextPrimary)
                    .padding(.horizontal, 10)
                    .frame(height: 24)
                    .background(Color(hex: 0x1C1614).opacity(0.94), in: Capsule())
                    .fixedSize()

                PinShape()
                    .fill(LinearGradient(colors: [.chopMandarinLight, .chopMandarinDeep], startPoint: .top, endPoint: .bottom))
                    .overlay {
                        PinShape().stroke(.white, lineWidth: 2)
                    }
                    .overlay(alignment: .top) {
                        Circle()
                            .fill(.white)
                            .frame(width: 10, height: 10)
                            .padding(.top, 11)
                    }
                    .frame(width: 32, height: 42)
                    .shadow(color: .black.opacity(0.35), radius: 5, y: 3)
            }
            // Squash and stretch about the tip, where the pin touches the ground.
            .scaleEffect(x: 2 - drop.stretch, y: drop.stretch, anchor: .bottom)
            .offset(y: drop.offset)
            .opacity(drop.opacity)
        } keyframes: { _ in
            KeyframeTrack(\.offset) {
                LinearKeyframe(-160, duration: 1.3)
                CubicKeyframe(0, duration: 0.3)
            }
            KeyframeTrack(\.opacity) {
                LinearKeyframe(0, duration: 1.3)
                LinearKeyframe(1, duration: 0.12)
            }
            KeyframeTrack(\.stretch) {
                LinearKeyframe(1, duration: 1.3)
                LinearKeyframe(1.12, duration: 0.3)
                SpringKeyframe(0.82, duration: 0.12, spring: .snappy)
                SpringKeyframe(1, duration: 0.5, spring: .bouncy)
            }
        }
        .onAppear {
            hasLanded = true
        }
        .accessibilityHidden(true)
    }
}

/// A teardrop whose point sits at the bottom centre of its frame.
private struct PinShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = rect.width / 2
        let center = CGPoint(x: rect.midX, y: rect.minY + radius)
        let tip = CGPoint(x: rect.midX, y: rect.maxY)

        var path = Path()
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
    @Previewable @State var viewModel = OnboardingViewModel(placeService: SampleDeliveryPlaceService())

    ZStack {
        OnboardingBackground(style: .ember)
        DeliveryPlaceView(viewModel: viewModel, place: .sample, spiceNamespace: namespace)
    }
    .preferredColorScheme(.dark)
    .task {
        // Walk to this step the way a person would, so the landmark chips are filled in.
        viewModel.skip()
        viewModel.advance()
        viewModel.advance()
        await viewModel.requestLocation()
    }
}
