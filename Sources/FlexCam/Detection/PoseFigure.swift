import CoreGraphics
import Vision

/// A pose as a 2D stick figure, the way the camera sees it. Units are torso lengths
/// (shoulders to hips), the origin sits between the shoulders, and y points up.
/// Joint names only say which arm is which on screen: the arm keyed "right" is on the image's left,
/// like a front-facing athlete's right arm in an unmirrored camera frame.
struct PoseFigure: Equatable {
    enum Facing {
        case front, side, back, threeQuarterFront, threeQuarterBack
    }

    enum Part: Hashable {
        case upperArms, forearms, shoulders, torso, thighs, shins
    }

    typealias Joints = BodyGeometry.Joints
    typealias Arm = (shoulder: CGPoint, elbow: CGPoint, wrist: CGPoint)

    let facing: Facing
    let joints: Joints
    /// Center of the head. The face isn't a joint here because back poses hide it.
    let head: CGPoint

    /// The arm on the image's left, then the one on its right.
    var arms: [Arm] {
        [(joints[.rightShoulder]!, joints[.rightElbow]!, joints[.rightWrist]!),
         (joints[.leftShoulder]!, joints[.leftElbow]!, joints[.leftWrist]!)]
    }

    /// The same pose done to the other side.
    var mirrored: PoseFigure {
        let swapped: [VNHumanBodyPoseObservation.JointName: VNHumanBodyPoseObservation.JointName] = [
            .rightShoulder: .leftShoulder, .leftShoulder: .rightShoulder,
            .rightElbow: .leftElbow, .leftElbow: .rightElbow,
            .rightWrist: .leftWrist, .leftWrist: .rightWrist,
            .rightHip: .leftHip, .leftHip: .rightHip,
            .rightKnee: .leftKnee, .leftKnee: .rightKnee,
            .rightAnkle: .leftAnkle, .leftAnkle: .rightAnkle,
        ]
        var flipped: Joints = [:]
        for (name, point) in joints {
            flipped[swapped[name] ?? name] = CGPoint(x: -point.x, y: point.y)
        }
        return PoseFigure(facing: facing, joints: flipped, head: CGPoint(x: -head.x, y: head.y))
    }

    /// Blends from this figure (t = 0) into `other` (t = 1). Arms swing around the shoulder and
    /// elbow, so they keep their length instead of cutting through the body halfway.
    func blended(to other: PoseFigure, t: CGFloat) -> PoseFigure {
        func lerp(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
        }
        func swing(from origin: CGPoint, _ a: CGPoint, _ b: CGPoint, aBase: CGPoint, bBase: CGPoint) -> CGPoint {
            let start = atan2(a.y - aBase.y, a.x - aBase.x)
            var turn = atan2(b.y - bBase.y, b.x - bBase.x) - start
            if turn > .pi { turn -= 2 * .pi }
            if turn < -.pi { turn += 2 * .pi }
            let angle = start + turn * t
            let length = BodyGeometry.distance(a, aBase) * (1 - t) + BodyGeometry.distance(b, bBase) * t
            return CGPoint(x: origin.x + cos(angle) * length, y: origin.y + sin(angle) * length)
        }

        var result = joints
        for (name, point) in joints {
            if let target = other.joints[name] { result[name] = lerp(point, target) }
        }
        let limbs: [(VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName)] = [
            (.rightShoulder, .rightElbow, .rightWrist), (.leftShoulder, .leftElbow, .leftWrist),
        ]
        for (shoulder, elbow, wrist) in limbs {
            let s = result[shoulder]!
            let e = swing(from: s, joints[elbow]!, other.joints[elbow]!, aBase: joints[shoulder]!, bBase: other.joints[shoulder]!)
            result[elbow] = e
            result[wrist] = swing(from: e, joints[wrist]!, other.joints[wrist]!, aBase: joints[elbow]!, bBase: other.joints[elbow]!)
        }
        return PoseFigure(facing: t < 0.5 ? facing : other.facing, joints: result, head: lerp(head, other.head))
    }
}

// MARK: Catalog

extension PoseFigure {
    static func figure(for pose: BodybuildingPose) -> PoseFigure {
        switch pose {
        case .frontDoubleBiceps: symmetric(.front, elbow: (-0.97, 0.05), wrist: (-0.9, 0.58))
        case .backDoubleBiceps: symmetric(.back, elbow: (-0.97, 0.05), wrist: (-0.9, 0.58))
        case .overheadDoubleBiceps: symmetric(.front, elbow: (-0.85, 0.35), wrist: (-0.6, 0.85))
        case .frontLatSpread: symmetric(.front, elbow: (-0.8, -0.45), wrist: (-0.3, -0.85))
        case .backLatSpread: symmetric(.back, elbow: (-0.8, -0.45), wrist: (-0.3, -0.85))
        case .handsOnHipsMostMuscular: symmetric(.front, elbow: (-0.6, -0.35), wrist: (-0.28, -0.85))
        case .mostMuscular: symmetric(.front, elbow: (-0.65, -0.35), wrist: (-0.1, -0.55))
        case .absAndThighs: symmetric(.front, elbow: (-0.75, 0.45), wrist: (-0.15, 0.55))
        case .vacuum: symmetric(.front, elbow: (-0.72, 0.5), wrist: (-0.12, 0.62))
        case .victoryPose: symmetric(.front, elbow: (-0.6, 0.52), wrist: (-0.8, 1.02))
        case .frontRelaxed: symmetric(.front, elbow: (-0.5, -0.55), wrist: (-0.56, -1.08))
        case .backRelaxed: symmetric(.back, elbow: (-0.5, -0.55), wrist: (-0.56, -1.08))
        case .sideRelaxed: relaxed(.side)
        // Side poses face the image's left, so both hands sit toward negative x.
        case .sideChest:
            make(.side, screenLeft: ((-0.12, -0.5), (-0.5, -0.42)), screenRight: ((0.02, -0.45), (-0.48, -0.47)))
        case .sideTriceps:
            make(.side, screenLeft: ((0.0, -0.6), (0.08, -1.1)), screenRight: ((0.22, -0.5), (0.12, -1.05)))
        case .frontSingleBiceps:
            make(.front, screenLeft: ((-0.97, 0.05), (-0.9, 0.58)), screenRight: ((0.8, -0.45), (0.3, -0.85)))
        case .physiqueFront:
            make(.front, screenLeft: ((-0.55, -0.52), (-0.62, -1.04)), screenRight: ((0.8, -0.45), (0.3, -0.85)))
        case .physiqueBack:
            make(.back, screenLeft: ((-0.55, -0.52), (-0.62, -1.04)), screenRight: ((0.8, -0.45), (0.3, -0.85)))
        case .arnoldThreeQuarterBack:
            make(.threeQuarterBack, screenLeft: ((-0.85, 0.02), (-0.72, 0.5)), screenRight: ((0.4, -0.52), (0.42, -1.05)))
        case .zanePose:
            make(.threeQuarterFront, screenLeft: ((-0.55, 0.55), (0.0, 0.78)), screenRight: ((0.6, 0.5), (0.05, 0.72)))
        }
    }

    /// Arms hanging loose in the same stance: where every pose animation starts.
    static func relaxed(_ facing: Facing) -> PoseFigure {
        if facing == .side {
            return make(.side, screenLeft: ((-0.04, -0.6), (-0.02, -1.13)), screenRight: ((0.1, -0.58), (0.13, -1.1)))
        }
        let shoulder = stance(facing).shoulder
        return symmetric(facing, elbow: (-shoulder - 0.1, -0.58), wrist: (-shoulder - 0.14, -1.11))
    }

    /// Both arms the same, given for the arm on the image's left.
    private static func symmetric(_ facing: Facing, elbow: (CGFloat, CGFloat), wrist: (CGFloat, CGFloat)) -> PoseFigure {
        make(facing, screenLeft: (elbow, wrist), screenRight: ((-elbow.0, elbow.1), (-wrist.0, wrist.1)))
    }

    private static func make(
        _ facing: Facing,
        screenLeft: ((CGFloat, CGFloat), (CGFloat, CGFloat)),
        screenRight: ((CGFloat, CGFloat), (CGFloat, CGFloat))
    ) -> PoseFigure {
        let s = stance(facing)
        func p(_ xy: (CGFloat, CGFloat)) -> CGPoint { CGPoint(x: xy.0, y: xy.1) }
        let joints: Joints = [
            .neck: .zero,
            .rightShoulder: CGPoint(x: -s.shoulder, y: 0), .leftShoulder: CGPoint(x: s.shoulder, y: 0),
            .rightElbow: p(screenLeft.0), .rightWrist: p(screenLeft.1),
            .leftElbow: p(screenRight.0), .leftWrist: p(screenRight.1),
            .rightHip: CGPoint(x: -s.hip, y: -1), .leftHip: CGPoint(x: s.hip, y: -1),
            .rightKnee: CGPoint(x: s.knees.0, y: -1.85), .leftKnee: CGPoint(x: s.knees.1, y: -1.85),
            .rightAnkle: CGPoint(x: s.ankles.0, y: -2.7), .leftAnkle: CGPoint(x: s.ankles.1, y: -2.7),
        ]
        return PoseFigure(facing: facing, joints: joints, head: CGPoint(x: s.headX, y: 0.42))
    }

    /// Half the shoulder and hip width, where the legs stand, and how far the head turns.
    private static func stance(_ facing: Facing) -> (shoulder: CGFloat, hip: CGFloat, knees: (CGFloat, CGFloat), ankles: (CGFloat, CGFloat), headX: CGFloat) {
        switch facing {
        case .front, .back: (0.37, 0.18, (-0.2, 0.2), (-0.22, 0.22), 0)
        case .threeQuarterFront: (0.27, 0.14, (-0.16, 0.16), (-0.18, 0.18), -0.04)
        case .threeQuarterBack: (0.27, 0.14, (-0.16, 0.16), (-0.18, 0.18), 0.04)
        case .side: (0.06, 0.06, (-0.1, 0.04), (-0.05, 0.08), -0.07)
        }
    }
}

/// The loop the pose figures play: relaxed, into the pose, hold, and back out.
enum PoseAnimation {
    static let cycle: TimeInterval = 4

    /// 0 is relaxed, 1 is the full pose.
    static func progress(at date: Date) -> CGFloat {
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle)
        func ease(_ x: Double) -> CGFloat { CGFloat(x * x * (3 - 2 * x)) }
        switch t {
        case ..<0.6: return 0
        case ..<1.6: return ease((t - 0.6) / 1.0)
        case ..<3.4: return 1
        default: return 1 - ease((t - 3.4) / 0.6)
        }
    }
}
