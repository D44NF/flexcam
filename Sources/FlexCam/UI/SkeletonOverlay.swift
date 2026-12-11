import SwiftUI
import Vision

/// The detection camera's latest skeleton. Separate from the engine so only the overlay
/// redraws ten times a second, not the whole window.
@MainActor
final class LiveSkeleton: ObservableObject {
    struct Snapshot: Equatable {
        /// Joints normalized to 0...1 with y pointing down, ready to place in a view.
        let points: [VNHumanBodyPoseObservation.JointName: CGPoint]
        /// Width over height of the analyzed frame.
        let aspect: CGFloat
    }

    @Published private(set) var snapshot: Snapshot?

    func update(joints: BodyGeometry.Joints, frameSize: CGSize) {
        guard !joints.isEmpty, frameSize.width > 0, frameSize.height > 0 else {
            snapshot = nil
            return
        }
        let points = joints.mapValues { CGPoint(x: $0.x / frameSize.width, y: 1 - $0.y / frameSize.height) }
        snapshot = Snapshot(points: points, aspect: frameSize.width / frameSize.height)
    }

    func clear() {
        snapshot = nil
    }
}

struct SkeletonOverlay: View {
    @ObservedObject var skeleton: LiveSkeleton
    let mirrored: Bool

    private static let bones: [(VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName)] = [
        (.leftShoulder, .rightShoulder), (.leftHip, .rightHip),
        (.leftShoulder, .leftHip), (.rightShoulder, .rightHip),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
        (.rightHip, .rightKnee), (.rightKnee, .rightAnkle),
        (.neck, .nose),
    ]

    var body: some View {
        Canvas { context, size in
            guard let snapshot = skeleton.snapshot else { return }
            // Same aspect-fit rectangle the preview layer uses.
            let frame: CGRect = {
                let viewAspect = size.width / max(size.height, 1)
                if viewAspect > snapshot.aspect {
                    let width = size.height * snapshot.aspect
                    return CGRect(x: (size.width - width) / 2, y: 0, width: width, height: size.height)
                }
                let height = size.width / snapshot.aspect
                return CGRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
            }()
            func place(_ point: CGPoint) -> CGPoint {
                CGPoint(x: frame.minX + (mirrored ? 1 - point.x : point.x) * frame.width,
                        y: frame.minY + point.y * frame.height)
            }

            var bones = Path()
            for (a, b) in Self.bones {
                guard let pa = snapshot.points[a], let pb = snapshot.points[b] else { continue }
                bones.move(to: place(pa))
                bones.addLine(to: place(pb))
            }
            context.stroke(bones, with: .color(Theme.gold.opacity(0.85)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            for point in snapshot.points.values {
                let center = place(point)
                context.fill(Path(ellipseIn: CGRect(x: center.x - 3.5, y: center.y - 3.5, width: 7, height: 7)), with: .color(.white))
            }
        }
        .allowsHitTesting(false)
    }
}
