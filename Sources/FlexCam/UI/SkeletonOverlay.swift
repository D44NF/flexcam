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
        /// Between the shoulders, normalized like `points`, smoothed over recent frames.
        let center: CGPoint?
        /// Torso length as a fraction of the frame height, smoothed like `center`.
        let torso: CGFloat?
    }

    @Published private(set) var snapshot: Snapshot?

    func update(joints: BodyGeometry.Joints, frameSize: CGSize) {
        guard !joints.isEmpty, frameSize.width > 0, frameSize.height > 0 else {
            snapshot = nil
            return
        }
        let points = joints.mapValues { CGPoint(x: $0.x / frameSize.width, y: 1 - $0.y / frameSize.height) }
        var center: CGPoint?
        var torso: CGFloat?
        if let ls = points[.leftShoulder], let rs = points[.rightShoulder], let length = BodyGeometry.torsoLength(joints) {
            // Light smoothing keeps the coach's ghost from jittering with every frame.
            let blend: CGFloat = snapshot?.center == nil ? 1 : 0.35
            let newCenter = BodyGeometry.midpoint(ls, rs)
            let old = snapshot?.center ?? newCenter
            center = CGPoint(x: old.x + (newCenter.x - old.x) * blend, y: old.y + (newCenter.y - old.y) * blend)
            let newTorso = length / frameSize.height
            torso = (snapshot?.torso ?? newTorso) * (1 - blend) + newTorso * blend
        }
        snapshot = Snapshot(points: points, aspect: frameSize.width / frameSize.height, center: center, torso: torso)
    }

    func clear() {
        snapshot = nil
    }

    /// The aspect-fit rectangle a preview layer of this aspect ratio fills inside `size`.
    static func fittedFrame(aspect: CGFloat, in size: CGSize) -> CGRect {
        let viewAspect = size.width / max(size.height, 1)
        if viewAspect > aspect {
            let width = size.height * aspect
            return CGRect(x: (size.width - width) / 2, y: 0, width: width, height: size.height)
        }
        let height = size.width / aspect
        return CGRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
    }
}

/// The coach's faded figure over the detection camera, playing the pose to copy. It stands where
/// the athlete is, at their size; before anyone is tracked it waits in the middle of the frame.
struct GhostOverlay: View {
    @ObservedObject var skeleton: LiveSkeleton
    let pose: BodybuildingPose
    /// The figure turned the way the athlete does the pose.
    let figureMirrored: Bool
    let previewMirrored: Bool
    /// Freezes the animation for screenshots.
    var progress: CGFloat?

    var body: some View {
        TimelineView(.animation(paused: progress != nil)) { timeline in
            Canvas { context, size in
                let snapshot = skeleton.snapshot
                let frame = LiveSkeleton.fittedFrame(aspect: snapshot?.aspect ?? 16 / 9, in: size)
                let center = snapshot?.center ?? CGPoint(x: 0.5, y: 0.5)
                let neck = CGPoint(x: frame.minX + (previewMirrored ? 1 - center.x : center.x) * frame.width,
                                   y: frame.minY + center.y * frame.height)
                let unit = (snapshot?.torso ?? 0.3) * frame.height

                let target = PoseFigure.figure(for: pose)
                let shown = figureMirrored ? target.mirrored : target
                let t = progress ?? PoseAnimation.progress(at: timeline.date)
                let figure = PoseFigure.relaxed(shown.facing).blended(to: shown, t: t)
                let style = FigureRenderer.Style(body: .white, highlighted: Set(pose.muscles.map(\.part)), opacity: 0.4)
                var clipped = context
                clipped.clip(to: Path(frame))
                FigureRenderer.draw(figure, in: clipped, unit: unit, style: style) { p in
                    CGPoint(x: neck.x + (previewMirrored ? -p.x : p.x) * unit, y: neck.y - p.y * unit)
                }
            }
        }
        .allowsHitTesting(false)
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
            let frame = LiveSkeleton.fittedFrame(aspect: snapshot.aspect, in: size)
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
