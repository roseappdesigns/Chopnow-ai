//
//  DeliveryScooterView.swift
//  Chopnow
//

import SwiftUI
import RealityKit
import UIKit
import simd

/// A small 3D delivery scooter with its rider, built from simple shapes and seen from
/// behind and above, the way a tilted map looks down on the road.
///
/// The background is transparent, so the scooter can sit on top of a map.
struct DeliveryScooterView: View {
    /// How far the scooter is turned away from straight ahead, in radians. Positive turns right.
    var yaw: Double = 0
    /// How far the scooter leans into a turn, in radians. Positive leans right.
    var lean: Double = 0
    /// The camera's angle above the ground, in degrees. Match the map's tilt so the scooter
    /// looks like it is standing on the map.
    var cameraElevation: Double = 32

    @State private var scooter = Entity()

    var body: some View {
        RealityView { content in
            content.camera = .virtual

            Self.assemble(scooter)
            content.add(scooter)

            // Look at the middle of the scooter from behind and above.
            let camera = Entity()
            var lens = PerspectiveCameraComponent()
            lens.fieldOfViewInDegrees = 28
            camera.components.set(lens)

            let elevation = Float(cameraElevation * .pi / 180)
            let distance: Float = 5.4
            let target: SIMD3<Float> = [0, Self.cameraTargetHeight, 0]
            let position = target + SIMD3<Float>(0, sin(elevation), cos(elevation)) * distance
            camera.look(at: target, from: position, relativeTo: nil)
            content.add(camera)

            // A sun over the rider's right shoulder gives the shapes clear light and shade.
            let sun = DirectionalLight()
            sun.light.intensity = 3200
            sun.look(at: .zero, from: [2.5, 5, 3], relativeTo: nil)
            content.add(sun)
        } update: { _ in
            // Turn about the vertical axis, then lean about the direction of travel.
            let turn = simd_quatf(angle: Float(-yaw), axis: [0, 1, 0])
            let tilt = simd_quatf(angle: Float(-lean), axis: [0, 0, 1])
            scooter.orientation = turn * tilt
        }
        .accessibilityHidden(true)
    }

    /// Height above the ground, in metres, that the camera aims at. The wheels touch the
    /// ground this far below the centre of the view.
    static let cameraTargetHeight: Float = 0.6

    // MARK: - Model

    private static let mandarin = UIColor(red: 1.0, green: 0.42, blue: 0.21, alpha: 1)
    private static let charcoal = UIColor(red: 0.13, green: 0.12, blue: 0.12, alpha: 1)
    private static let cream = UIColor(red: 0.96, green: 0.95, blue: 0.93, alpha: 1)

    /// Builds the scooter under `root`. Sizes are in metres; the scooter faces away from the
    /// camera, along the negative z-axis, with its wheels resting on y = 0.
    private static func assemble(_ root: Entity) {
        let wheelRadius: Float = 0.26

        // Wheels: cylinders turned on their side.
        for z in [Float(-0.62), 0.62] {
            let wheel = part(.generateCylinder(height: 0.13, radius: wheelRadius), charcoal, at: [0, wheelRadius, z], roughness: 0.9)
            wheel.orientation = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
            root.addChild(wheel)

            let hub = part(.generateCylinder(height: 0.14, radius: 0.1), cream, at: [0, wheelRadius, z])
            hub.orientation = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
            root.addChild(hub)
        }

        // Footboard joining the two wheels.
        root.addChild(part(.generateBox(size: [0.34, 0.1, 0.95], cornerRadius: 0.04), charcoal, at: [0, 0.3, 0]))

        // Rear body under the seat.
        root.addChild(part(.generateBox(size: [0.4, 0.38, 0.66], cornerRadius: 0.1), mandarin, at: [0, 0.5, 0.42]))

        // Seat.
        root.addChild(part(.generateBox(size: [0.34, 0.09, 0.52], cornerRadius: 0.04), charcoal, at: [0, 0.73, 0.34], roughness: 0.8))

        // Front shield, raked back slightly.
        let shield = part(.generateBox(size: [0.38, 0.66, 0.12], cornerRadius: 0.06), mandarin, at: [0, 0.62, -0.5])
        shield.orientation = simd_quatf(angle: 0.2, axis: [1, 0, 0])
        root.addChild(shield)

        // Steering column and handlebar.
        root.addChild(part(.generateCylinder(height: 0.46, radius: 0.035), charcoal, at: [0, 1.04, -0.44]))
        let handlebar = part(.generateCylinder(height: 0.6, radius: 0.03), charcoal, at: [0, 1.26, -0.43])
        handlebar.orientation = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
        root.addChild(handlebar)

        // Headlight: unlit so it always glows.
        let headlight = ModelEntity(
            mesh: .generateSphere(radius: 0.075),
            materials: [UnlitMaterial(color: UIColor(red: 1, green: 0.95, blue: 0.75, alpha: 1))]
        )
        headlight.position = [0, 0.9, -0.58]
        root.addChild(headlight)

        // Insulated delivery box behind the rider.
        root.addChild(part(.generateBox(size: [0.5, 0.46, 0.46], cornerRadius: 0.06), cream, at: [0, 1.02, 0.7]))
        root.addChild(part(.generateBox(size: [0.52, 0.1, 0.48], cornerRadius: 0.04), mandarin, at: [0, 1.26, 0.7]))

        // Rider: torso, arms reaching for the handlebar, and a helmet.
        root.addChild(part(.generateBox(size: [0.34, 0.5, 0.24], cornerRadius: 0.1), charcoal, at: [0, 1.06, 0.2], roughness: 0.85))
        for x in [Float(-0.22), 0.22] {
            let arm = part(.generateCylinder(height: 0.56, radius: 0.05), charcoal, at: [x, 1.2, -0.14], roughness: 0.85)
            arm.orientation = simd_quatf(angle: 1.35, axis: [1, 0, 0])
            root.addChild(arm)
        }
        root.addChild(part(.generateSphere(radius: 0.16), mandarin, at: [0, 1.48, 0.16], roughness: 0.3))
    }

    private static func part(
        _ mesh: MeshResource,
        _ color: UIColor,
        at position: SIMD3<Float>,
        roughness: Float = 0.5
    ) -> ModelEntity {
        let material = SimpleMaterial(color: color, roughness: .float(roughness), isMetallic: false)
        let entity = ModelEntity(mesh: mesh, materials: [material])
        entity.position = position
        return entity
    }
}

#Preview {
    @Previewable @State var yaw = 0.0

    VStack(spacing: 24) {
        DeliveryScooterView(yaw: yaw, lean: yaw * 0.3)
            .frame(width: 260, height: 260)

        Slider(value: $yaw, in: -1.2...1.2)
            .padding(.horizontal, 40)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(hex: 0x2A3A2A))
}
