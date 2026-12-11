import Vision

/// Measurements on a 2D skeleton in pixel space (y pointing up).
enum BodyGeometry {
    typealias Joints = [VNHumanBodyPoseObservation.JointName: CGPoint]

    /// Shoulder midpoint to hip midpoint: a body-size unit that doesn't depend on camera distance.
    /// Seated at a desk the hips are usually hidden, so shoulder width and upper arms give lower
    /// bounds too. A 2D projection only ever shortens a length, so the longest estimate wins.
    static func torsoLength(_ j: Joints) -> CGFloat? {
        guard let ls = j[.leftShoulder], let rs = j[.rightShoulder] else { return nil }
        var estimates = [distance(ls, rs) * 1.2]
        if let hips = hipCenter(j) { estimates.append(distance(midpoint(ls, rs), hips)) }
        for (shoulder, elbow) in [(ls, j[.leftElbow]), (rs, j[.rightElbow])] {
            if let elbow { estimates.append(distance(shoulder, elbow) * 1.35) }
        }
        let length = estimates.max() ?? 0
        return length > 1 ? length : nil
    }

    static func hipCenter(_ j: Joints) -> CGPoint? {
        if let lh = j[.leftHip], let rh = j[.rightHip] { return midpoint(lh, rh) }
        return j[.root]
    }

    /// Shoulders this narrow mean the athlete is turned sideways.
    static func turnedSideways(_ j: Joints, torso: CGFloat) -> Bool {
        guard let ls = j[.leftShoulder], let rs = j[.rightShoulder] else { return false }
        return distance(ls, rs) < torso * 0.45
    }

    /// Head, shoulders and arms fit in the frame. Hips and legs may be cut off, since most
    /// people pose seated at their desk; the bottom edge doesn't count for the same reason.
    static func upperBodyInFrame(_ j: Joints, frameSize: CGSize) -> Bool {
        guard let torso = torsoLength(j), let ls = j[.leftShoulder], let rs = j[.rightShoulder] else { return false }
        // Facing the camera both elbows show; an elbow missing then is outside the frame.
        let elbows = [j[.leftElbow], j[.rightElbow]].compactMap { $0 }.count
        guard elbows == 2 || (elbows == 1 && turnedSideways(j, torso: torso)) else { return false }
        let margin = min(frameSize.width, frameSize.height) * 0.02
        let upper: [VNHumanBodyPoseObservation.JointName] = [
            .nose, .leftEye, .rightEye, .leftEar, .rightEar,
            .leftShoulder, .rightShoulder, .leftElbow, .rightElbow, .leftWrist, .rightWrist,
        ]
        let touchesEdge = upper.compactMap { j[$0] }.contains {
            $0.x < margin || $0.x > frameSize.width - margin || $0.y > frameSize.height - margin
        }
        // Room for the head even when it's turned away and has no joints.
        let headRoom = frameSize.height - max(ls.y, rs.y) > torso * 0.4
        return !touchesEdge && headRoom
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
    /// because there the elbows stay at shoulder height. Seated close to the camera the raised
    /// fist often leaves the frame, so an elbow above the face counts on its own.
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
            guard let e = j[elbow], let s = j[shoulder], e.y > s.y + torso * 0.3 else { return false }
            guard let w = j[wrist] else { return e.y > headY }
            return w.y > headY + torso * 0.4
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
