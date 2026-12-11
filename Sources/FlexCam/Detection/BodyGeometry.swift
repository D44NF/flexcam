import Vision

/// Measurements on a 2D skeleton in pixel space (y pointing up).
enum BodyGeometry {
    typealias Joints = [VNHumanBodyPoseObservation.JointName: CGPoint]

    /// Shoulder midpoint to hip midpoint: a body-size unit that doesn't change with arm poses.
    static func torsoLength(_ j: Joints) -> CGFloat? {
        guard let ls = j[.leftShoulder], let rs = j[.rightShoulder] else { return nil }
        let hips: CGPoint
        if let lh = j[.leftHip], let rh = j[.rightHip] {
            hips = midpoint(lh, rh)
        } else if let root = j[.root] {
            hips = root
        } else {
            return nil
        }
        let length = distance(midpoint(ls, rs), hips)
        return length > 1 ? length : nil
    }

    /// How fast the body moves, in torso lengths per second. Uses the second-largest joint
    /// movement: a pose change often moves only one arm, and one glitchy joint shouldn't count.
    static func motion(from earlier: Joints, to later: Joints, seconds: Double, torso: CGFloat) -> Double? {
        let shared = later.keys.filter { earlier[$0] != nil }
        guard shared.count >= 5, seconds > 0, torso > 0 else { return nil }
        let moves = shared.map { distance(later[$0]!, earlier[$0]!) }.sorted(by: >)
        return Double(moves[1] / torso) / seconds
    }

    /// An arm stretched up with the wrist clearly above the head. Double biceps doesn't count,
    /// because there the elbows stay at shoulder height.
    static func handRaised(_ j: Joints) -> Bool {
        guard let torso = torsoLength(j) else { return false }
        let face: [VNHumanBodyPoseObservation.JointName] = [.nose, .leftEye, .rightEye, .leftEar, .rightEar]
        guard let headY = face.compactMap({ j[$0]?.y }).max() ?? j[.neck].map({ $0.y + torso * 0.35 }) else {
            return false
        }
        let arms: [(VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName)] = [
            (.leftWrist, .leftElbow, .leftShoulder),
            (.rightWrist, .rightElbow, .rightShoulder),
        ]
        return arms.contains { wrist, elbow, shoulder in
            guard let w = j[wrist], let e = j[elbow], let s = j[shoulder] else { return false }
            return w.y > headY + torso * 0.4 && e.y > s.y + torso * 0.3
        }
    }

    static func midpoint(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}

/// Settles flickering per-frame classifications: a pose counts once it wins a majority of recent samples.
struct PoseVote {
    private var recent: [BodybuildingPose?] = []
    private let window = 5
    private let quorum = 3

    mutating func add(_ pose: BodybuildingPose?) -> BodybuildingPose? {
        recent.append(pose)
        if recent.count > window { recent.removeFirst() }
        let counts = Dictionary(grouping: recent.compactMap { $0 }, by: { $0 }).mapValues(\.count)
        guard let best = counts.max(by: { $0.value < $1.value }), best.value >= quorum else { return nil }
        return best.key
    }

    mutating func reset() {
        recent.removeAll()
    }
}
