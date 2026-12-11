import Metal
import SceneKit
import SwiftUI

/// The scene around the anatomy figure: a turntable for it, a camera and stage lights.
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
        if let model = AnatomyModel.shared {
            turntable.addChildNode(model.node(for: pose))
        }

        // Camera and lights stay put while the turntable turns.
        let camera = SCNCamera()
        camera.fieldOfView = 22
        camera.zNear = 1
        camera.zFar = 30
        let cameraNode = SCNNode()
        cameraNode.name = "camera"
        cameraNode.camera = camera
        cameraNode.simdPosition = [0, -0.3, 11.5]
        cameraNode.simdLook(at: [0, -0.72, 0])
        scene.rootNode.addChildNode(cameraNode)

        scene.rootNode.addChildNode(light(.ambient, intensity: 420))
        scene.rootNode.addChildNode(light(.directional, intensity: 900, from: [-4, 6, 8]))
        // A warm rim from behind, the stage's gold.
        scene.rootNode.addChildNode(light(.directional, intensity: 500, color: NSColor(Theme.gold), from: [5, 3, -6]))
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

/// A still of the pose's figure for lists, where a live 3D view per row would be too heavy.
struct MannequinThumbnail: View {
    let pose: BodybuildingPose
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image).resizable().scaledToFit()
            }
        }
        .task(id: pose) { image = await MannequinThumbnails.shared.image(for: pose) }
    }
}

/// Renders each pose's still once, off the main thread, and keeps it.
actor MannequinThumbnails {
    static let shared = MannequinThumbnails()
    private var cache: [BodybuildingPose: NSImage] = [:]
    private lazy var renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)

    func image(for pose: BodybuildingPose) -> NSImage {
        if let cached = cache[pose] { return cached }
        let scene = Mannequin.scene(for: pose)
        renderer.scene = scene
        renderer.pointOfView = scene.rootNode.childNode(withName: "camera", recursively: false)
        let image = renderer.snapshot(atTime: 0, with: CGSize(width: 120, height: 184), antialiasingMode: .multisampling4X)
        cache[pose] = image
        return image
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
