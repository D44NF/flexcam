import SceneKit
import SwiftUI

/// Builds the pose mannequin: a smooth gray body with a pad for every muscle group,
/// the ones the pose shows off in red.
enum Mannequin {
    /// Turned a little from straight on, so the figure reads as 3D before anyone drags it.
    static let restingYaw: Float = .pi / 9

    static func scene(for pose: BodybuildingPose) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = NSColor.clear
        let turntable = SCNNode()
        turntable.name = "turntable"
        turntable.simdEulerAngles.y = restingYaw
        scene.rootNode.addChildNode(turntable)
        Builder(skeleton: PoseSkeleton3D(pose: pose), flexed: Set(pose.muscles), root: turntable).build()

        // Camera and lights stay put while the turntable turns.
        let camera = SCNCamera()
        camera.fieldOfView = 22
        camera.zNear = 1
        camera.zFar = 30
        let cameraNode = SCNNode()
        cameraNode.name = "camera"
        cameraNode.camera = camera
        cameraNode.simdPosition = [0, -0.35, 11]
        cameraNode.simdLook(at: [0, -0.85, 0])
        scene.rootNode.addChildNode(cameraNode)

        scene.rootNode.addChildNode(light(.ambient, intensity: 380))
        scene.rootNode.addChildNode(light(.directional, intensity: 850, from: [-4, 6, 8]))
        // A warm rim from behind, the stage's gold.
        scene.rootNode.addChildNode(light(.directional, intensity: 450, color: NSColor(Theme.gold), from: [5, 3, -6]))
        return scene
    }

    private static func light(_ type: SCNLight.LightType, intensity: CGFloat, color: NSColor = .white, from position: SIMD3<Float>? = nil) -> SCNNode {
        let light = SCNLight()
        light.type = type
        light.intensity = intensity
        light.color = color
        let node = SCNNode()
        node.light = light
        if let position {
            node.simdPosition = position
            node.simdLook(at: [0, -0.9, 0])
        }
        return node
    }

    private struct Builder {
        let skeleton: PoseSkeleton3D
        let flexed: Set<Muscle>
        let root: SCNNode

        private static let skin = material(NSColor(white: 0.66, alpha: 1))
        private static let relaxedMuscle = material(NSColor(white: 0.8, alpha: 1))
        // A faint glow keeps the red bright on the side facing away from the key light.
        private static let flexedMuscle = material(NSColor(Theme.flex), glow: NSColor(Theme.flex).blended(withFraction: 0.75, of: .black) ?? .black)

        func build() {
            let j = skeleton.joints
            let forward = skeleton.forward

            // Torso, in its own turned frame so the pads can be placed front, back and sides.
            let torso = SCNNode()
            torso.simdOrientation = skeleton.turn
            root.addChildNode(torso)
            ellipsoid([0, -0.3, 0], radii: [0.36, 0.42, 0.22], in: torso)
            ellipsoid([0, -0.72, 0], radii: [0.24, 0.26, 0.16], in: torso)
            ellipsoid([0, -0.97, 0], radii: [0.26, 0.15, 0.17], in: torso)
            capsule([0, 0, 0], [0, 0.26, 0], radius: 0.085, in: torso)
            for x: Float in [-1, 1] {
                ellipsoid([0.16 * x, -0.18, 0.17], radii: [0.17, 0.13, 0.08], muscle: .chest, in: torso)
                ellipsoid([0.2 * x, -0.68, 0.07], radii: [0.07, 0.15, 0.09], muscle: .obliques, in: torso)
                ellipsoid([0.28 * x, -0.38, 0.1], radii: [0.055, 0.1, 0.065], muscle: .serratus, in: torso)
                ellipsoid([0.27 * x, -0.42, -0.06], radii: [0.12, 0.28, 0.11], muscle: .lats, in: torso)
                ellipsoid([0.13 * x, 0.04, -0.04], radii: [0.17, 0.09, 0.1], muscle: .traps, in: torso)
                ellipsoid([0.15 * x, -0.22, -0.18], radii: [0.15, 0.15, 0.07], muscle: .upperBack, in: torso)
                ellipsoid([0.12 * x, -1.02, -0.12], radii: [0.14, 0.14, 0.11], muscle: .glutes, in: torso)
                // A six-pack; each row sits on the belly's curve.
                for (y, z): (Float, Float) in [(-0.46, 0.185), (-0.6, 0.145), (-0.74, 0.15)] {
                    ellipsoid([0.074 * x, y, z], radii: [0.07, 0.058, 0.04], muscle: .abs, in: torso)
                }
            }
            ellipsoid(skeleton.head, radii: [0.14, 0.17, 0.155], orientation: skeleton.turn, in: root)

            capsule(j[.rightShoulder]!, j[.leftShoulder]!, radius: 0.1, in: root)
            for (shoulder, elbow, wrist) in [(j[.rightShoulder]!, j[.rightElbow]!, j[.rightWrist]!),
                                             (j[.leftShoulder]!, j[.leftElbow]!, j[.leftWrist]!)] {
                ellipsoid(shoulder, radii: [0.14, 0.14, 0.14], muscle: .shoulders, in: root)
                capsule(shoulder, elbow, radius: 0.085, in: root)
                ellipsoid(elbow, radii: [0.075, 0.075, 0.075], in: root)
                capsule(elbow, wrist, radius: 0.068, in: root)
                let fist = wrist + simd_normalize(wrist - elbow) * 0.06
                ellipsoid(fist, radii: [0.07, 0.08, 0.065], orientation: Self.along(elbow, wrist, side: forward), in: root)

                let bulge = PoseSkeleton3D.flexSide(from: shoulder, to: elbow, next: wrist, forward: forward)
                pad(on: (shoulder, elbow), at: 0.55, offset: bulge * 0.05, radii: [0.08, 0.21, 0.075], side: bulge, muscle: .biceps)
                pad(on: (shoulder, elbow), at: 0.45, offset: bulge * -0.05, radii: [0.08, 0.22, 0.07], side: bulge, muscle: .triceps)
                let front = PoseSkeleton3D.flexSide(from: elbow, to: wrist, next: nil, forward: forward)
                pad(on: (elbow, wrist), at: 0.33, offset: .zero, radii: [0.085, 0.18, 0.08], side: front, muscle: .forearms)
            }

            for (hip, knee, ankle) in [(j[.rightHip]!, j[.rightKnee]!, j[.rightAnkle]!), (j[.leftHip]!, j[.leftKnee]!, j[.leftAnkle]!)] {
                capsule(hip, knee, radius: 0.13, in: root)
                ellipsoid(knee, radii: [0.1, 0.1, 0.1], in: root)
                capsule(knee, ankle, radius: 0.08, in: root)
                ellipsoid(ankle + forward * 0.08 + [0, -0.05, 0], radii: [0.065, 0.045, 0.14], orientation: skeleton.turn, in: root)

                let thighFront = PoseSkeleton3D.flexSide(from: hip, to: knee, next: nil, forward: forward)
                pad(on: (hip, knee), at: 0.5, offset: thighFront * 0.065, radii: [0.125, 0.33, 0.09], side: thighFront, muscle: .quads)
                pad(on: (hip, knee), at: 0.5, offset: thighFront * -0.065, radii: [0.115, 0.3, 0.085], side: thighFront, muscle: .hamstrings)
                let shinFront = PoseSkeleton3D.flexSide(from: knee, to: ankle, next: nil, forward: forward)
                pad(on: (knee, ankle), at: 0.3, offset: shinFront * -0.05, radii: [0.085, 0.19, 0.075], side: shinFront, muscle: .calves)
            }
        }

        /// A muscle stretched along a bone, `at` a fraction of the way from its start.
        private func pad(on bone: (SIMD3<Float>, SIMD3<Float>), at fraction: Float, offset: SIMD3<Float>,
                         radii: SIMD3<Float>, side: SIMD3<Float>, muscle: Muscle) {
            let center = bone.0 + (bone.1 - bone.0) * fraction + offset
            ellipsoid(center, radii: radii, orientation: Self.along(bone.0, bone.1, side: side), muscle: muscle, in: root)
        }

        private func ellipsoid(_ center: SIMD3<Float>, radii: SIMD3<Float>, orientation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1),
                               muscle: Muscle? = nil, in parent: SCNNode) {
            let sphere = SCNSphere(radius: 1)
            sphere.segmentCount = 28
            sphere.firstMaterial = muscle.map { flexed.contains($0) ? Self.flexedMuscle : Self.relaxedMuscle } ?? Self.skin
            let node = SCNNode(geometry: sphere)
            node.name = muscle.map { "muscle.\($0.rawValue)" }
            node.simdPosition = center
            node.simdOrientation = orientation
            node.simdScale = radii
            parent.addChildNode(node)
        }

        private func capsule(_ a: SIMD3<Float>, _ b: SIMD3<Float>, radius: CGFloat, in parent: SCNNode) {
            let geometry = SCNCapsule(capRadius: radius, height: CGFloat(simd_distance(a, b)) + radius * 2)
            geometry.firstMaterial = Self.skin
            let node = SCNNode(geometry: geometry)
            node.simdPosition = (a + b) / 2
            node.simdOrientation = Self.along(a, b, side: [0, 0, 1])
            parent.addChildNode(node)
        }

        /// Turns a shape's y axis along the bone and its z axis toward `side`.
        static func along(_ a: SIMD3<Float>, _ b: SIMD3<Float>, side: SIMD3<Float>) -> simd_quatf {
            let y = simd_normalize(b - a)
            var z = side - simd_dot(side, y) * y
            if simd_length(z) < 1e-3 { z = simd_cross(y, abs(y.x) < 0.9 ? [1, 0, 0] : [0, 1, 0]) }
            z = simd_normalize(z)
            return simd_quatf(simd_float3x3(columns: (simd_cross(y, z), y, z)))
        }

        private static func material(_ color: NSColor, glow: NSColor = .black) -> SCNMaterial {
            let material = SCNMaterial()
            material.lightingModel = .blinn
            material.diffuse.contents = color
            material.emission.contents = glow
            material.specular.contents = NSColor(white: 0.25, alpha: 1)
            material.shininess = 30
            return material
        }
    }
}

/// A pose as a 3D mannequin with the muscles it shows in red. Drag sideways to turn it.
struct PoseMannequinView: View {
    let pose: BodybuildingPose
    @State private var turn: Float = 0
    @State private var turnAtDragStart: Float?
    @Environment(\.strings) private var s

    var body: some View {
        MannequinScene(pose: pose, yaw: Mannequin.restingYaw + turn)
            .overlay {
                // SwiftUI handles the drag so SceneKit's own camera control (and its zoom) stays off.
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 2)
                            .onChanged { value in
                                let start = turnAtDragStart ?? turn
                                turnAtDragStart = start
                                turn = start + Float(value.translation.width) * 0.012
                            }
                            .onEnded { _ in turnAtDragStart = nil }
                    )
            }
            .help(s.dragToTurn)
            .accessibilityElement()
            .accessibilityLabel(pose.title)
    }
}

private struct MannequinScene: NSViewRepresentable {
    let pose: BodybuildingPose
    let yaw: Float

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        return view
    }

    func updateNSView(_ view: SCNView, context: Context) {
        if context.coordinator.pose != pose {
            context.coordinator.pose = pose
            let scene = Mannequin.scene(for: pose)
            view.scene = scene
            view.pointOfView = scene.rootNode.childNode(withName: "camera", recursively: false)
        }
        view.scene?.rootNode.childNode(withName: "turntable", recursively: false)?.simdEulerAngles.y = yaw
    }

    final class Coordinator {
        var pose: BodybuildingPose?
    }
}

/// A pose with its mannequin, name and the muscles it flexes; on the stage, in the sidebar and with photos.
struct PoseCard: View {
    let pose: BodybuildingPose
    @Environment(\.strings) private var s

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PoseMannequinView(pose: pose)
                .frame(height: 250)
            Text(pose.title.uppercased())
                .font(Theme.display(20))
                .foregroundStyle(Theme.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            FlowLayout(spacing: 5) {
                ForEach(pose.muscles, id: \.self) { muscle in
                    Text(s.muscle(muscle))
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.flex.opacity(0.18), in: Capsule())
                        .foregroundStyle(Theme.flex)
                }
            }
        }
        .padding(14)
        .frame(width: 230, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.hairline))
    }
}
