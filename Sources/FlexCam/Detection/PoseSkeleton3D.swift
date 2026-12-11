import simd
import Vision

/// A pose's figure lifted into 3D for the mannequin. Same units and axes as `PoseFigure`
/// (torso lengths, origin between the shoulders, y up), plus z toward the viewer.
/// Seen straight on, elbows and wrists land exactly where the 2D figure has them; their depth
/// comes from keeping each arm bone at a real length, so it only shows once the mannequin turns.
/// Joints are keyed by screen side like `PoseFigure`: "right" is the one on the image's left.
struct PoseSkeleton3D {
    typealias JointName = VNHumanBodyPoseObservation.JointName

    static let upperArm: Float = 0.6
    static let forearm: Float = 0.55

    let joints: [JointName: SIMD3<Float>]
    let head: SIMD3<Float>
    /// Flexing poses clench the fists; the relaxed and physique stances keep the hands open.
    let fists: Bool
    /// Turn of the torso around the vertical axis; 0 faces the viewer.
    let yaw: Float
    /// The way the chest points.
    var forward: SIMD3<Float> { SIMD3(sin(yaw), 0, cos(yaw)) }
    var turn: simd_quatf { simd_quatf(angle: yaw, axis: [0, 1, 0]) }

    /// Poses with the hands behind the head, where the forearms reach back instead of forward.
    private static let handsBehindHead: Set<BodybuildingPose> = [.absAndThighs, .vacuum, .zanePose]

    private static let openHands: Set<BodybuildingPose> = [.frontRelaxed, .sideRelaxed, .backRelaxed, .physiqueFront, .physiqueBack]

    /// Side poses' joint depths, toward the camera, instead of what the bone lengths give. Their figures
    /// don't show how far apart the arms are, and keeping the lengths sinks the near arm into the body.
    static let sideDepths: [BodybuildingPose: [JointName: Float]] = [
        // The near fist crosses in front of the belly and the far hand grabs its wrist.
        .sideChest: [.leftElbow: 0.45, .leftWrist: 0, .rightElbow: -0.45, .rightWrist: -0.08],
        // Both arms hang by the sides, the near one showing its triceps.
        .sideTriceps: [.leftElbow: 0.45, .leftWrist: 0.42, .rightElbow: -0.45, .rightWrist: -0.42],
    ]

    init(pose: BodybuildingPose) {
        let figure = PoseFigure.figure(for: pose)
        let yaw = Self.yaw(figure.facing)
        let turn = simd_quatf(angle: yaw, axis: [0, 1, 0])
        let forward = turn.act([0, 0, 1])
        var joints: [JointName: SIMD3<Float>] = [.neck: .zero]

        // The torso and legs keep their real width and only turn; side views just look narrow.
        let shoulders = [SIMD3<Float>(-0.37, 0, 0), SIMD3(0.37, 0, 0)].map { turn.act($0) }.sorted(by: Self.isScreenLeft)
        joints[.rightShoulder] = shoulders[0]
        joints[.leftShoulder] = shoulders[1]
        let legs = [-1, 1].map { (side: Float) in
            [SIMD3<Float>(0.18 * side, -1, 0), SIMD3(0.2 * side, -1.85, 0), SIMD3(0.22 * side, -2.7, 0)].map { turn.act($0) }
        }
        .sorted { Self.isScreenLeft($0[0], $1[0]) }
        for (leg, names) in zip(legs, [[JointName.rightHip, .rightKnee, .rightAnkle], [.leftHip, .leftKnee, .leftAnkle]]) {
            for (point, name) in zip(leg, names) { joints[name] = point }
        }

        for (shoulderName, elbowName, wristName) in [(JointName.rightShoulder, JointName.rightElbow, JointName.rightWrist),
                                                     (.leftShoulder, .leftElbow, .leftWrist)] {
            let shoulder = joints[shoulderName]!
            // Arms reach the way the chest points; seen from the side, toward the body's middle.
            let toward: Float = forward.z > 0.1 ? 1 : forward.z < -0.1 ? -1 : (shoulder.z > 0 ? -1 : 1)
            let elbow = Self.place(figure.joints[elbowName]!, from: shoulder, length: Self.upperArm, depthSign: toward)
            let wristSign = Self.handsBehindHead.contains(pose) ? -toward : toward
            joints[elbowName] = elbow
            joints[wristName] = Self.place(figure.joints[wristName]!, from: elbow, length: Self.forearm, depthSign: wristSign)
            for name in [elbowName, wristName] {
                if let depth = Self.sideDepths[pose]?[name] { joints[name]!.z = depth }
            }
        }

        self.joints = joints
        self.head = turn.act([0, 0.42, 0.03])
        self.yaw = yaw
        self.fists = !Self.openHands.contains(pose)
    }

    /// The side of a bone from `a` to `b` a flexed muscle bulges toward: where the next bone folds
    /// (a biceps peaks toward its forearm), or the way the chest points when the limb is straight.
    static func flexSide(from a: SIMD3<Float>, to b: SIMD3<Float>, next c: SIMD3<Float>?, forward: SIMD3<Float>) -> SIMD3<Float> {
        let axis = simd_normalize(b - a)
        func across(_ v: SIMD3<Float>) -> SIMD3<Float> { v - simd_dot(v, axis) * axis }
        if let c {
            let fold = across(c - b)
            if simd_length(fold) > 0.08 { return simd_normalize(fold) }
        }
        let front = across(forward)
        return simd_length(front) > 0.01 ? simd_normalize(front) : simd_normalize(across([0, 0, 1]))
    }

    /// Facing the image's left turns the chest toward -x, matching the 2D figures' side poses.
    private static func yaw(_ facing: PoseFigure.Facing) -> Float {
        switch facing {
        case .front: 0
        case .threeQuarterFront: -.pi / 4
        case .side: -.pi / 2
        case .threeQuarterBack: .pi * 3 / 4
        case .back: .pi
        }
    }

    /// Keeps the 2D position and puts the joint as far in front of or behind `origin` as a bone of
    /// `length` needs; a 2D bone that's already long enough stays flat.
    private static func place(_ point: CGPoint, from origin: SIMD3<Float>, length: Float, depthSign: Float) -> SIMD3<Float> {
        let x = Float(point.x), y = Float(point.y)
        let flat = (x - origin.x) * (x - origin.x) + (y - origin.y) * (y - origin.y)
        return SIMD3(x, y, origin.z + depthSign * max(0, length * length - flat).squareRoot())
    }

    /// Screen order; side views stack both sides at one x, so the far one counts as the left.
    private static func isScreenLeft(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Bool {
        abs(a.x - b.x) > 0.01 ? a.x < b.x : a.z < b.z
    }
}
