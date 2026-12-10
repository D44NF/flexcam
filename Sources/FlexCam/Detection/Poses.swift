import Vision

enum BodybuildingPose: String, CaseIterable, Identifiable {
    case frontRelaxed, sideRelaxed, backRelaxed
    case frontDoubleBiceps, frontLatSpread, sideChest
    case backDoubleBiceps, backLatSpread, sideTriceps
    case absAndThighs, mostMuscular, favoriteClassic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .frontRelaxed: "Front relaxed"
        case .sideRelaxed: "Side relaxed"
        case .backRelaxed: "Back relaxed"
        case .frontDoubleBiceps: "Front double biceps"
        case .frontLatSpread: "Front lat spread"
        case .sideChest: "Side chest"
        case .backDoubleBiceps: "Back double biceps"
        case .backLatSpread: "Back lat spread"
        case .sideTriceps: "Side triceps"
        case .absAndThighs: "Abdominals and thighs"
        case .mostMuscular: "Most muscular"
        case .favoriteClassic: "Favorite classic pose"
        }
    }

    /// What the voice calls out, phrased like a judge.
    var callout: String {
        switch self {
        case .sideRelaxed: "Quarter turn. Side relaxed"
        case .backRelaxed, .backDoubleBiceps, .backLatSpread: "Turn around. \(title)"
        default: title
        }
    }
}

enum RoutinePreset: String, CaseIterable, Identifiable {
    case bodybuilding, classicPhysique, checkIn

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bodybuilding: "Bodybuilding mandatories"
        case .classicPhysique: "Classic Physique"
        case .checkIn: "Progress check-in"
        }
    }

    var poses: [BodybuildingPose] {
        switch self {
        case .bodybuilding:
            [.frontDoubleBiceps, .frontLatSpread, .sideChest, .backDoubleBiceps,
             .backLatSpread, .sideTriceps, .absAndThighs, .mostMuscular]
        case .classicPhysique:
            [.frontDoubleBiceps, .sideChest, .backDoubleBiceps, .absAndThighs, .favoriteClassic]
        case .checkIn:
            [.frontRelaxed, .sideRelaxed, .backRelaxed, .frontDoubleBiceps, .backDoubleBiceps]
        }
    }
}

/// Rough 2D rules that recognize the classic poses from Vision body joints.
/// Only used to label photos, so it returns nil whenever it isn't fairly sure.
enum PoseClassifier {
    typealias Joints = [VNHumanBodyPoseObservation.JointName: CGPoint]

    /// Joints are in pixel space with y pointing up.
    static func classify(_ j: Joints) -> BodybuildingPose? {
        guard let ls = j[.leftShoulder], let rs = j[.rightShoulder],
              let le = j[.leftElbow], let re = j[.rightElbow] else { return nil }
        let shoulderMid = CGPoint(x: (ls.x + rs.x) / 2, y: (ls.y + rs.y) / 2)
        let hipMid: CGPoint
        if let lh = j[.leftHip], let rh = j[.rightHip] {
            hipMid = CGPoint(x: (lh.x + rh.x) / 2, y: (lh.y + rh.y) / 2)
        } else if let root = j[.root] {
            hipMid = root
        } else {
            return nil
        }

        let torso = max(hypot(shoulderMid.x - hipMid.x, shoulderMid.y - hipMid.y), 1)
        let half = max(hypot(ls.x - rs.x, ls.y - rs.y) / 2, 1)
        // No face joints means the athlete shows their back.
        let facingAway = j[.nose] == nil && j[.leftEye] == nil && j[.rightEye] == nil
        let elbows = [le, re]
        let wrists = [j[.leftWrist], j[.rightWrist]].compactMap { $0 }
        func outward(_ p: CGPoint) -> CGFloat { abs(p.x - shoulderMid.x) }

        // Narrow shoulders: turned sideways. Hands clasped in front of the body is a side chest.
        if half * 2 < torso * 0.45 {
            if wrists.count == 2,
               hypot(wrists[0].x - wrists[1].x, wrists[0].y - wrists[1].y) < torso * 0.4,
               wrists.allSatisfy({ $0.y > hipMid.y }) {
                return .sideChest
            }
            return nil
        }

        // Elbows out at shoulder height: double biceps, or hands behind the head.
        if elbows.allSatisfy({ $0.y > shoulderMid.y - torso * 0.3 && outward($0) > half * 1.1 }) {
            if wrists.isEmpty { return facingAway ? nil : .absAndThighs }
            guard wrists.count == 2 else { return nil }
            if wrists.allSatisfy({ outward($0) < half * 0.8 && $0.y > shoulderMid.y }) {
                return facingAway ? nil : .absAndThighs
            }
            let forearmsUp = zip(elbows, wrists).allSatisfy { elbow, wrist in
                wrist.y > elbow.y + torso * 0.15 && outward(wrist) > half * 0.8
            }
            if forearmsUp { return facingAway ? .backDoubleBiceps : .frontDoubleBiceps }
            return nil
        }

        guard wrists.count == 2 else { return nil }

        // Fists pulled together in front of the stomach.
        if !facingAway,
           wrists.allSatisfy({ outward($0) < half * 0.4 && $0.y < shoulderMid.y && $0.y > hipMid.y - torso * 0.3 }),
           elbows.allSatisfy({ outward($0) > half * 0.9 }) {
            return .mostMuscular
        }

        // Hands on the waist with elbows flared wide.
        let handsOnWaist = wrists.allSatisfy {
            $0.y < shoulderMid.y - torso * 0.4 && $0.y > hipMid.y - torso * 0.15 && outward($0) < half * 1.3
        }
        let elbowsFlared = elbows.allSatisfy { outward($0) > half * 1.15 && $0.y < shoulderMid.y && $0.y > hipMid.y }
        if handsOnWaist && elbowsFlared { return facingAway ? .backLatSpread : .frontLatSpread }

        // Arms hanging along the body.
        let armsDown = wrists.allSatisfy { $0.y < hipMid.y + torso * 0.25 }
            && elbows.allSatisfy { outward($0) < half * 1.3 && $0.y < shoulderMid.y - torso * 0.3 }
        if armsDown { return facingAway ? .backRelaxed : .frontRelaxed }

        return nil
    }
}
