import Vision

enum BodybuildingPose: String, CaseIterable, Identifiable {
    case frontDoubleBiceps, frontLatSpread, sideChest, backDoubleBiceps
    case backLatSpread, sideTriceps, absAndThighs, mostMuscular
    case frontRelaxed, sideRelaxed, backRelaxed
    case vacuum, overheadDoubleBiceps, frontSingleBiceps, handsOnHipsMostMuscular
    case arnoldThreeQuarterBack, zanePose, victoryPose
    case physiqueFront, physiqueBack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .frontDoubleBiceps: "Front double biceps"
        case .frontLatSpread: "Front lat spread"
        case .sideChest: "Side chest"
        case .backDoubleBiceps: "Back double biceps"
        case .backLatSpread: "Back lat spread"
        case .sideTriceps: "Side triceps"
        case .absAndThighs: "Abdominals and thighs"
        case .mostMuscular: "Most muscular"
        case .frontRelaxed: "Front relaxed"
        case .sideRelaxed: "Side relaxed"
        case .backRelaxed: "Back relaxed"
        case .vacuum: "Vacuum"
        case .overheadDoubleBiceps: "Overhead double biceps"
        case .frontSingleBiceps: "Front single biceps"
        case .handsOnHipsMostMuscular: "Hands-on-hips most muscular"
        case .arnoldThreeQuarterBack: "Arnold three-quarter back"
        case .zanePose: "Zane pose"
        case .victoryPose: "Victory pose"
        case .physiqueFront: "Physique front pose"
        case .physiqueBack: "Physique back pose"
        }
    }

    var group: PoseGroup {
        switch self {
        case .frontDoubleBiceps, .frontLatSpread, .sideChest, .backDoubleBiceps,
             .backLatSpread, .sideTriceps, .absAndThighs, .mostMuscular: .mandatory
        case .frontRelaxed, .sideRelaxed, .backRelaxed: .quarterTurns
        case .vacuum, .overheadDoubleBiceps, .frontSingleBiceps, .handsOnHipsMostMuscular: .classic
        case .arnoldThreeQuarterBack, .zanePose, .victoryPose: .legends
        case .physiqueFront, .physiqueBack: .physique
        }
    }

    /// The muscles the pose shows off, most important first.
    var muscles: [Muscle] {
        switch self {
        case .frontDoubleBiceps: [.biceps, .shoulders, .chest, .abs, .quads]
        case .frontLatSpread: [.lats, .chest, .shoulders, .quads]
        case .sideChest: [.chest, .shoulders, .biceps, .quads, .calves]
        case .backDoubleBiceps: [.biceps, .upperBack, .lats, .hamstrings, .calves]
        case .backLatSpread: [.lats, .upperBack, .hamstrings, .calves]
        case .sideTriceps: [.triceps, .shoulders, .chest, .quads, .calves]
        case .absAndThighs: [.abs, .obliques, .serratus, .quads]
        case .mostMuscular: [.traps, .chest, .shoulders, .forearms]
        case .frontRelaxed: [.shoulders, .lats, .abs, .quads]
        case .sideRelaxed: [.chest, .shoulders, .glutes, .hamstrings, .calves]
        case .backRelaxed: [.upperBack, .lats, .glutes, .hamstrings, .calves]
        case .vacuum: [.abs, .obliques, .serratus, .lats]
        case .overheadDoubleBiceps: [.biceps, .lats, .serratus, .abs]
        case .frontSingleBiceps: [.biceps, .forearms, .lats, .obliques]
        case .handsOnHipsMostMuscular: [.traps, .shoulders, .chest]
        case .arnoldThreeQuarterBack: [.biceps, .upperBack, .lats, .obliques, .calves]
        case .zanePose: [.abs, .serratus, .obliques, .lats]
        case .victoryPose: [.lats, .shoulders, .biceps, .serratus]
        case .physiqueFront: [.shoulders, .lats, .abs, .chest]
        case .physiqueBack: [.lats, .upperBack, .shoulders]
        }
    }

    var facing: PoseFigure.Facing { PoseFigure.figure(for: self).facing }
}

/// How the pose library groups poses.
enum PoseGroup: String, CaseIterable, Identifiable {
    case mandatory, quarterTurns, classic, legends, physique

    var id: String { rawValue }

    var poses: [BodybuildingPose] { BodybuildingPose.allCases.filter { $0.group == self } }
}

enum Muscle: String, CaseIterable {
    case biceps, triceps, forearms, shoulders, chest, lats, traps, upperBack
    case abs, obliques, serratus, glutes, quads, hamstrings, calves

    /// Where the muscle sits on the pose figure, for highlighting.
    var part: PoseFigure.Part {
        switch self {
        case .biceps, .triceps: .upperArms
        case .forearms: .forearms
        case .shoulders: .shoulders
        case .chest, .lats, .traps, .upperBack, .abs, .obliques, .serratus: .torso
        case .glutes, .quads, .hamstrings: .thighs
        case .calves: .shins
        }
    }
}

enum RoutinePreset: String, CaseIterable, Identifiable {
    case bodybuilding, classicPhysique, checkIn, custom

    var id: String { rawValue }

    /// Empty for `custom`, whose poses the athlete picks.
    var poses: [BodybuildingPose] {
        switch self {
        case .bodybuilding:
            [.frontDoubleBiceps, .frontLatSpread, .sideChest, .backDoubleBiceps,
             .backLatSpread, .sideTriceps, .absAndThighs, .mostMuscular]
        case .classicPhysique:
            [.frontDoubleBiceps, .sideChest, .backDoubleBiceps, .absAndThighs, .vacuum]
        case .checkIn:
            [.frontRelaxed, .sideRelaxed, .backRelaxed, .frontDoubleBiceps, .backDoubleBiceps]
        case .custom:
            []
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
              let le = j[.leftElbow], let re = j[.rightElbow],
              let torso = BodyGeometry.torsoLength(j) else { return nil }
        let shoulderMid = BodyGeometry.midpoint(ls, rs)
        // Seated at a desk the hips are hidden; an upright torso puts them straight below.
        let hipMid = BodyGeometry.hipCenter(j) ?? CGPoint(x: shoulderMid.x, y: shoulderMid.y - torso)
        let half = max(BodyGeometry.distance(ls, rs) / 2, 1)
        // No face joints means the athlete shows their back.
        let facingAway = j[.nose] == nil && j[.leftEye] == nil && j[.rightEye] == nil
        let elbows = [le, re]
        let wrists = [j[.leftWrist], j[.rightWrist]].compactMap { $0 }
        func outward(_ p: CGPoint) -> CGFloat { abs(p.x - shoulderMid.x) }

        // Turned sideways with hands clasped in front of the body is a side chest.
        if BodyGeometry.turnedSideways(j, torso: torso) {
            if wrists.count == 2,
               hypot(wrists[0].x - wrists[1].x, wrists[0].y - wrists[1].y) < torso * 0.4,
               wrists.allSatisfy({ $0.y > hipMid.y }) {
                return .sideChest
            }
            return nil
        }

        // Elbows out at shoulder height: double biceps, or hands behind the head.
        if elbows.allSatisfy({ $0.y > shoulderMid.y - torso * 0.3 && outward($0) > half * 1.1 }) {
            // A fist next to the head is often hidden or low-confidence, so judge the arms we can see.
            let arms = [(le, j[.leftWrist]), (re, j[.rightWrist])].compactMap { elbow, wrist in
                wrist.map { (elbow: elbow, wrist: $0) }
            }
            if arms.isEmpty { return facingAway ? nil : .absAndThighs }
            if arms.allSatisfy({ outward($0.wrist) < half * 0.8 && $0.wrist.y > shoulderMid.y }) {
                return facingAway ? nil : .absAndThighs
            }
            let forearmsUp = arms.allSatisfy { arm in
                arm.wrist.y > arm.elbow.y + torso * 0.1 && outward(arm.wrist) > half * 0.8
            }
            if forearmsUp { return facingAway ? .backDoubleBiceps : .frontDoubleBiceps }
            return nil
        }

        // Fists pulled together in front of the stomach.
        if !facingAway, wrists.count == 2,
           wrists.allSatisfy({ outward($0) < half * 0.4 && $0.y < shoulderMid.y && $0.y > hipMid.y - torso * 0.3 }),
           elbows.allSatisfy({ outward($0) > half * 0.9 }) {
            return .mostMuscular
        }

        // Hands on the waist with elbows flared wide. Seated, the hands are often below the desk
        // or the frame; then the elbows must flare wider so arms resting on a desk don't count.
        let handsOnWaist = wrists.allSatisfy {
            $0.y < shoulderMid.y - torso * 0.4 && $0.y > hipMid.y - torso * 0.15 && outward($0) < half * 1.3
        }
        let flare = wrists.isEmpty ? 1.3 : 1.15
        let elbowsFlared = elbows.allSatisfy { outward($0) > half * flare && $0.y < shoulderMid.y && $0.y > hipMid.y }
        if handsOnWaist && elbowsFlared { return facingAway ? .backLatSpread : .frontLatSpread }

        guard wrists.count == 2 else { return nil }

        // Arms hanging along the body.
        let armsDown = wrists.allSatisfy { $0.y < hipMid.y + torso * 0.25 }
            && elbows.allSatisfy { outward($0) < half * 1.3 && $0.y < shoulderMid.y - torso * 0.3 }
        if armsDown { return facingAway ? .backRelaxed : .frontRelaxed }

        return nil
    }
}
