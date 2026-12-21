//
//  LiveTrackingView.swift
//  Chopnow
//

import SwiftUI
import MapKit
import CoreLocation

/// N6 · Live tracking. The rider on the map, when they arrive, and how far the order has got.
struct LiveTrackingView: View {
    let session: AppSession
    let orderID: Order.ID
    let onClose: () -> Void
    /// Opens help for this order. The help button is hidden when nil.
    var onHelp: (() -> Void)?

    @State private var cameraPosition: MapCameraPosition = .region(Self.region)
    @State private var hasAppeared = false

    // TODO: Use the real route from the kitchen to the person's gate once riders are live.
    private static let route = DeliveryRoute.introDemo

    /// Roughly how much of the map the sheet covers.
    private static let sheetAllowance: CGFloat = 330

    /// The area that shows the whole route with some room around it.
    private static var region: MKCoordinateRegion {
        let latitudes = route.coordinates.map(\.latitude)
        let longitudes = route.coordinates.map(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max(),
              let west = longitudes.min(), let east = longitudes.max() else {
            return MKCoordinateRegion()
        }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (south + north) / 2, longitude: (west + east) / 2),
            span: MKCoordinateSpan(latitudeDelta: (north - south) * 1.7 + 0.001, longitudeDelta: (east - west) * 1.7 + 0.001)
        )
    }

    var body: some View {
        ZStack(alignment: .top) {
            // Keep the map below the status bar and clip it; see `DeliveryPlaceView`.
            Color.chopCanvas
                .ignoresSafeArea()

            if let order = session.order(withID: orderID) {
                map(order)
                    .clipped()

                LinearGradient(
                    stops: [
                        .init(color: Color.chopCanvas, location: 0),
                        .init(color: Color.chopCanvas.opacity(0.6), location: 0.35),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 150)
                .allowsHitTesting(false)

                VStack(spacing: 0) {
                    topBar(order)
                        .padding(.horizontal, 16)

                    Spacer(minLength: 0)

                    sheet(order)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            hasAppeared = true
        }
        .sensoryFeedback(.success, trigger: session.order(withID: orderID)?.status == .delivered)
    }

    // MARK: - Map

    private func map(_ order: Order) -> some View {
        let rider = Self.route.sample(at: order.status == .delivered ? 1 : order.rideProgress)

        return Map(position: $cameraPosition, interactionModes: [.pan, .zoom]) {
            // Round caps on near-zero dashes draw the route as a row of dots.
            MapPolyline(coordinates: Self.route.coordinates)
                .stroke(Color.chopMandarinLight, style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [0.1, 11]))

            if let start = Self.route.start {
                Annotation(order.item.kitchen, coordinate: start, anchor: .top) {
                    // Below the road, clear of the rider.
                    MapLabel(text: order.item.kitchen, systemImage: "fork.knife")
                        .padding(.top, 26)
                }
                .annotationTitles(.hidden)
            }

            if let destination = Self.route.destination {
                Annotation("Your gate", coordinate: destination, anchor: .bottom) {
                    // Above the road, clear of the rider.
                    MapLabel(text: String(localized: "Your gate"), systemImage: "house.fill")
                        .padding(.bottom, 30)
                }
                .annotationTitles(.hidden)
            }

            Annotation(order.riderName, coordinate: rider.coordinate) {
                ZStack {
                    Ellipse()
                        .fill(.black.opacity(0.45))
                        .frame(width: 26, height: 26)
                        .blur(radius: 5)

                    // Seen from almost straight above, turned to face the way the rider is going.
                    DeliveryScooterView(yaw: rider.heading * .pi / 180, cameraElevation: 68)
                        .frame(width: 72, height: 72)
                        .offset(y: -6)
                }
                .allowsHitTesting(false)
            }
            .annotationTitles(.hidden)
        }
        .mapStyle(.hybrid(elevation: .flat, pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        // Treat the area behind the sheet as covered, so the route centres above it and
        // the Maps logo and legal link stay in view.
        .safeAreaPadding(.bottom, Self.sheetAllowance)
        .safeAreaPadding(.top, 60)
        .overlay {
            Color.black.opacity(0.3)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Top bar

    private func topBar(_ order: Order) -> some View {
        HStack(spacing: 10) {
            GlassIconButton(systemImage: "chevron.down", accessibilityLabel: "Close", action: onClose)

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Circle()
                    .fill(order.status == .delivered ? Color.chopSuccess : Color.chopMandarinLight)
                    .frame(width: 8, height: 8)
                    .phaseAnimator([false, true]) { content, isDim in
                        content.opacity(isDim && order.isActive ? 0.35 : 1)
                    } animation: { _ in
                        .easeInOut(duration: 0.8)
                    }

                Text(verbatim: arrivalText(order))
                    .font(.jakarta(.semibold, size: 14, relativeTo: .subheadline))
                    .foregroundStyle(Color.chopTextPrimary)
                    .contentTransition(.numericText())
                    .animation(.default, value: arrivalText(order))
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(Color(hex: 0x1C1614).opacity(0.94), in: Capsule())
            .overlay {
                Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 1)
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            // Balances the close button so the pill sits in the middle.
            Color.clear
                .frame(width: 44, height: 44)
        }
        .frame(height: 52)
    }

    /// Minutes until the rider arrives.
    private func minutesLeft(_ order: Order) -> Int {
        switch order.status {
        case .onTheWay:
            // The sample ride stands in for the last six minutes of a real one.
            max(Int((6 * (1 - order.rideProgress)).rounded(.up)), 1)
        default:
            max(Int((order.expectedAt.timeIntervalSinceNow / 60).rounded(.up)), 1)
        }
    }

    private func arrivalText(_ order: Order) -> String {
        if order.status == .delivered {
            let time = (order.deliveredAt ?? .now).shortClock
            return String(localized: "Delivered at \(time)")
        }
        return String(localized: "Arriving \(order.expectedAt.shortClock) · \(minutesLeft(order)) min")
    }

    // MARK: - Sheet

    private func sheet(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(.white.opacity(0.3))
                .frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)
                .accessibilityHidden(true)

            riderRow(order)
                .padding(.top, 14)

            StatusSteps(status: order.status)
                .padding(.top, 18)

            SpiceNote(text: spiceText(order))
                .padding(.top, 16)
                .animation(.smooth(duration: 0.3), value: order.status)

            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)
                .padding(.top, 14)

            HStack {
                Text(verbatim: "#\(order.id) · \(order.item.name)")
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text("\(order.total.ugx) · Paid")
                    .font(.jakarta(.semibold, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextPrimary)
            }
            .padding(.top, 12)

            if order.status == .delivered {
                HStack(spacing: 10) {
                    if let onHelp {
                        SecondaryButton(title: Text("Get help"), action: onHelp)
                    }
                    PrimaryButton(title: "Done", action: onClose)
                }
                .padding(.top, 14)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color(hex: 0x1A1210))
                .overlay {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                        .strokeBorder(.white.opacity(0.1), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.5), radius: 24, y: -6)
                .ignoresSafeArea(edges: .bottom)
        }
        .animation(.smooth(duration: 0.4), value: order.status)
        .offset(y: hasAppeared ? 0 : 420)
        .animation(.spring(duration: 0.7, bounce: 0.18).delay(0.2), value: hasAppeared)
    }

    private func riderRow(_ order: Order) -> some View {
        HStack(spacing: 12) {
            Text(verbatim: "\(order.riderName.prefix(1))K")
                .font(.jakarta(.bold, size: 16, relativeTo: .body))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(LinearGradient.chopBrand, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: headline(order))
                    .font(.jakarta(.semibold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Color.chopTextPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(verbatim: "Boda · UEB 123K · ★ 4.9")
                    .font(.jakarta(.regular, size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.chopTextSecondary)
            }

            Spacer(minLength: 8)

            // TODO: Open chat with, and call, the rider once riders are live.
            GlassIconButton(systemImage: "message", accessibilityLabel: "Message rider") {}
            GlassIconButton(systemImage: "phone", accessibilityLabel: "Call rider") {}
        }
    }

    private func headline(_ order: Order) -> String {
        switch order.status {
        case .confirmed: String(localized: "Order confirmed")
        case .cooking: String(localized: "\(order.item.kitchen) is cooking")
        case .onTheWay: String(localized: "\(order.riderName) K. is on the way")
        case .delivered: String(localized: "\(order.riderName) K. delivered your order")
        }
    }

    private func spiceText(_ order: Order) -> String {
        switch order.status {
        case .confirmed:
            String(localized: "Payment received. \(order.item.kitchen) is starting on your \(order.item.name.lowercased()).")
        case .cooking:
            String(localized: "\(order.riderName) is waiting at the kitchen. I’ll show him here as soon as he sets off.")
        case .onTheWay:
            String(localized: "\(order.riderName) is \(minutesLeft(order)) min away. Watch him come down the road here.")
        case .delivered:
            String(localized: "Enjoy your meal, \(session.firstName). If anything is off, tell me and I’ll sort it out.")
        }
    }
}

// MARK: - Pieces

/// A dark label for a place on the map.
private struct MapLabel: View {
    let text: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.chopMandarinLight)

            Text(verbatim: text)
                .font(.jakarta(.medium, size: 12, relativeTo: .caption))
                .foregroundStyle(Color.chopTextPrimary)
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Color(hex: 0x1C1614).opacity(0.94), in: Capsule())
        .overlay {
            Capsule().strokeBorder(Color.chopMandarin.opacity(0.5), lineWidth: 1)
        }
        .fixedSize()
        .accessibilityHidden(true)
    }
}

/// Four bars, one per stage of the order, filled up to the current one.
private struct StatusSteps: View {
    let status: Order.Status

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            ForEach(Order.Status.allCases, id: \.self) { step in
                VStack(alignment: .leading, spacing: 6) {
                    Capsule()
                        .fill(.white.opacity(0.12))
                        .overlay {
                            Capsule()
                                .fill(LinearGradient.chopBrand)
                                .opacity(step <= status ? 1 : 0)
                        }
                        .frame(height: 4)

                    Text(step.title)
                        .font(.jakarta(step == status ? .semibold : .regular, size: 11, relativeTo: .caption2))
                        .foregroundStyle(step <= status ? Color.chopTextPrimary : Color.chopTextSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .animation(.smooth(duration: 0.4), value: status)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Order status")
        .accessibilityValue(Text(status.title))
    }
}

#Preview {
    LiveTrackingView(session: .sampleOnTheWay(), orderID: 2481, onClose: {}) {}
}
