import CoreGraphics
import Vision

/// Which of the athlete's arms a correction is about.
enum Side: Equatable {
    case left, right, both
}

/// One correction the coach can ask for. Views and speech turn it into words.
enum FormCue: Equatable {
    case stepBack, moveToCenter, hitPose
    case faceCamera, turnSideways, turnAround
    case raiseElbow(Side), lowerElbow(Side), elbowOut(Side), elbowIn(Side)
    case raiseFist(Side), lowerFist(Side), fistOut(Side), fistIn(Side)
}

struct FormReport: Equatable {
    let pose: BodybuildingPose
    /// 0 to 100; deductions come from framing, the direction the athlete faces, and each arm.
    let score: Int
    /// Most important first.
    let cues: [FormCue]
    /// Whether the athlete does the pose to the other side than the figure shows it.
    let mirrored: Bool
}

/// Judges how closely the live skeleton matches a pose's figure. Arms are compared by direction,
/// so the score doesn't depend on how far the athlete is from the camera or how long their arms are.
enum FormCoach {
    private enum Segment { case upperArm, forearm }

    private enum Fix: CaseIterable {
        case raiseElbow, lowerElbow, elbowOut, elbowIn, raiseFist, lowerFist, fistOut, fistIn

        func cue(_ side: Side) -> FormCue {
            switch self {
            case .raiseElbow: .raiseElbow(side)
            case .lowerElbow: .lowerElbow(side)
            case .elbowOut: .elbowOut(side)
            case .elbowIn: .elbowIn(side)
            case .raiseFist: .raiseFist(side)
            case .lowerFist: .lowerFist(side)
            case .fistOut: .fistOut(side)
            case .fistIn: .fistIn(side)
            }
        }
    }

    private struct Comparison {
        var points = 0
        var segments = 0
        var fixes: [(fix: Fix, side: Side, points: Int)] = []
    }

    static func assess(_ j: BodyGeometry.Joints, frameSize: CGSize, target: BodybuildingPose) -> FormReport {
        var deductions: [(cue: FormCue, points: Int)] = []
        if !BodyGeometry.upperBodyInFrame(j, frameSize: frameSize) { deductions.append((.stepBack, 15)) }
        if let ls = j[.leftShoulder], let rs = j[.rightShoulder], frameSize.width > 0 {
            let x = BodyGeometry.midpoint(ls, rs).x / frameSize.width
            if x < 0.3 || x > 0.7 { deductions.append((.moveToCenter, 10)) }
        }

        let figure = PoseFigure.figure(for: target)
        guard let torso = BodyGeometry.torsoLength(j), let ls = j[.leftShoulder], let rs = j[.rightShoulder] else {
            return capped(deductions, pose: target)
        }
        if let cue = facingCue(j, torso: torso, wanted: figure.facing) { deductions.append((cue, 30)) }

        // Try the pose to either side, and either live arm against either figure arm: which arm is
        // on which side of the image depends on the way the athlete faces and on the camera.
        let neck = BodyGeometry.midpoint(ls, rs)
        let live: [(side: Side, shoulder: CGPoint, elbow: CGPoint?, wrist: CGPoint?)] = [
            (.left, ls, j[.leftElbow], j[.leftWrist]), (.right, rs, j[.rightElbow], j[.rightWrist]),
        ]
        var best: (comparison: Comparison, mirrored: Bool)?
        for mirrored in [false, true] {
            let arms = (mirrored ? figure.mirrored : figure).arms
            for pairing in [arms, arms.reversed()] {
                var comparison = Comparison()
                for (arm, model) in zip(live, pairing) {
                    let outward: CGFloat = arm.shoulder.x < neck.x ? -1 : 1
                    if let elbow = arm.elbow {
                        compare(from: arm.shoulder, to: elbow, model: (model.shoulder, model.elbow), segment: .upperArm,
                                outward: outward, side: arm.side, into: &comparison)
                        if let wrist = arm.wrist {
                            compare(from: elbow, to: wrist, model: (model.elbow, model.wrist), segment: .forearm,
                                    outward: outward, side: arm.side, into: &comparison)
                        }
                    }
                }
                if best == nil || comparison.points < best!.comparison.points {
                    best = (comparison, mirrored)
                }
            }
        }
        guard let best, best.comparison.segments > 0 else { return capped(deductions, pose: target) }

        // The same fix on both arms becomes one cue for both.
        for fix in Fix.allCases {
            let matches = best.comparison.fixes.filter { $0.fix == fix }
            guard let first = matches.first else { continue }
            let points = matches.reduce(0) { $0 + $1.points }
            deductions.append((fix.cue(matches.count > 1 ? .both : first.side), points))
        }
        let total = deductions.reduce(0) { $0 + $1.points }
        let cues = deductions.sorted { $0.points > $1.points }.map(\.cue)
        return FormReport(pose: target, score: max(0, min(100, 100 - total)), cues: cues, mirrored: best.mirrored)
    }

    /// Scores one limb by the angle between its direction and the figure's, and says which way to move it.
    private static func compare(from start: CGPoint, to end: CGPoint, model: (CGPoint, CGPoint), segment: Segment,
                                outward: CGFloat, side: Side, into comparison: inout Comparison) {
        guard let have = unit(end.x - start.x, end.y - start.y),
              let want = unit(model.1.x - model.0.x, model.1.y - model.0.y) else { return }
        comparison.segments += 1
        let degrees = acos(max(-1, min(1, have.x * want.x + have.y * want.y))) * 180 / .pi
        // Upper arms carry the pose; forearms vary more between athletes, so they get more slack.
        let points = segment == .upperArm
            ? min(30, max(0, (degrees - 15) * 0.8))
            : min(20, max(0, (degrees - 25) * 0.5))
        let rounded = Int(points.rounded())
        guard rounded > 0 else { return }
        comparison.points += rounded

        let dx = want.x - have.x
        let dy = want.y - have.y
        let fix: Fix = switch (segment, abs(dy) >= abs(dx)) {
        case (.upperArm, true): dy > 0 ? .raiseElbow : .lowerElbow
        case (.upperArm, false): dx * outward > 0 ? .elbowOut : .elbowIn
        case (.forearm, true): dy > 0 ? .raiseFist : .lowerFist
        case (.forearm, false): dx * outward > 0 ? .fistOut : .fistIn
        }
        comparison.fixes.append((fix, side, rounded))
    }

    private static func unit(_ x: CGFloat, _ y: CGFloat) -> CGPoint? {
        let length = hypot(x, y)
        return length > 0.0001 ? CGPoint(x: x / length, y: y / length) : nil
    }

    /// The pose needs a direction the athlete isn't facing: sideways, toward or away from the camera.
    private static func facingCue(_ j: BodyGeometry.Joints, torso: CGFloat, wanted: PoseFigure.Facing) -> FormCue? {
        let sideways = BodyGeometry.turnedSideways(j, torso: torso)
        let face: [VNHumanBodyPoseObservation.JointName] = [.nose, .leftEye, .rightEye]
        let faceVisible = face.contains { j[$0] != nil }
        switch wanted {
        case .front: return sideways || !faceVisible ? .faceCamera : nil
        case .back: return sideways || faceVisible ? .turnAround : nil
        case .side: return sideways ? nil : .turnSideways
        case .threeQuarterFront, .threeQuarterBack: return nil
        }
    }

    /// Without arms to compare, the score stays low until the athlete gets into the pose.
    private static func capped(_ deductions: [(cue: FormCue, points: Int)], pose: BodybuildingPose) -> FormReport {
        let framing = deductions.reduce(0) { $0 + $1.points }
        return FormReport(pose: pose, score: max(0, 40 - framing), cues: deductions.map(\.cue) + [.hitPose], mirrored: false)
    }
}
