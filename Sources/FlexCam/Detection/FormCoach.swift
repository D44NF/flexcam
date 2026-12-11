import Vision

/// One correction the coach can ask for. Views and speech turn it into words.
enum FormCue: Equatable {
    case stepBack, moveToCenter, hitPose
    case raiseElbows, raiseLeftElbow, raiseRightElbow, fistsHigher
    case flareLats, fistsTogether, handsBehindHead
}

struct FormReport: Equatable {
    let pose: BodybuildingPose?
    /// 0 to 100; deductions come from framing and from the pose's own form checks.
    let score: Int
    /// Most important first.
    let cues: [FormCue]
}

/// Judges the form of a recognized pose from the 2D skeleton. Measurements are in torso lengths,
/// so they don't depend on how far the athlete stands from the camera.
enum FormCoach {
    static func assess(_ j: BodyGeometry.Joints, frameSize: CGSize, pose: BodybuildingPose?) -> FormReport {
        var deductions: [(cue: FormCue, points: Int)] = []

        let face: [VNHumanBodyPoseObservation.JointName] = [.nose, .leftEye, .rightEye, .leftEar, .rightEar]
        let headVisible = face.contains { j[$0] != nil }
        let feetVisible = j[.leftAnkle] != nil || j[.rightAnkle] != nil
        if !headVisible || !feetVisible { deductions.append((.stepBack, 15)) }
        if let hips = hipCenter(j), frameSize.width > 0 {
            let x = hips.x / frameSize.width
            if x < 0.3 || x > 0.7 { deductions.append((.moveToCenter, 10)) }
        }

        guard let pose, let torso = BodyGeometry.torsoLength(j),
              let ls = j[.leftShoulder], let rs = j[.rightShoulder] else {
            let framing = deductions.reduce(0) { $0 + $1.points }
            return FormReport(pose: nil, score: max(0, 40 - framing), cues: deductions.map(\.cue) + [.hitPose])
        }
        let centerX = (ls.x + rs.x) / 2
        let halfShoulders = max(abs(ls.x - rs.x) / 2, 1)
        func outward(_ p: CGPoint) -> CGFloat { abs(p.x - centerX) / halfShoulders }

        switch pose {
        case .frontDoubleBiceps, .backDoubleBiceps:
            // Elbows level with or just above the shoulders.
            if let left = elevation(j[.leftElbow], above: ls, torso: torso),
               let right = elevation(j[.rightElbow], above: rs, torso: torso) {
                let floor: CGFloat = -0.05
                if left < floor && right < floor {
                    deductions.append((.raiseElbows, points(for: floor - min(left, right), scale: 100, cap: 30)))
                } else if left < floor || left < right - 0.1 {
                    deductions.append((.raiseLeftElbow, points(for: max(floor - left, right - left), scale: 100, cap: 25)))
                } else if right < floor || right < left - 0.1 {
                    deductions.append((.raiseRightElbow, points(for: max(floor - right, left - right), scale: 100, cap: 25)))
                }
            }
            // Fists well above the elbows peak the biceps.
            let peaks = [(j[.leftWrist], j[.leftElbow]), (j[.rightWrist], j[.rightElbow])].compactMap { wrist, elbow -> CGFloat? in
                guard let wrist, let elbow else { return nil }
                return (wrist.y - elbow.y) / torso
            }
            if let lowest = peaks.min(), lowest < 0.35 {
                deductions.append((.fistsHigher, points(for: 0.35 - lowest, scale: 60, cap: 20)))
            }

        case .frontLatSpread, .backLatSpread:
            let widths = [j[.leftElbow], j[.rightElbow]].compactMap { $0.map(outward) }
            if let narrowest = widths.min(), narrowest < 1.45 {
                deductions.append((.flareLats, points(for: 1.45 - narrowest, scale: 60, cap: 30)))
            }

        case .mostMuscular:
            if let lw = j[.leftWrist], let rw = j[.rightWrist] {
                let gap = BodyGeometry.distance(lw, rw) / torso
                if gap > 0.2 { deductions.append((.fistsTogether, points(for: gap - 0.2, scale: 80, cap: 25))) }
            }

        case .absAndThighs:
            let shoulderY = (ls.y + rs.y) / 2
            let wrists = [j[.leftWrist], j[.rightWrist]].compactMap { $0 }
            if wrists.contains(where: { $0.y < shoulderY }) { deductions.append((.handsBehindHead, 20)) }

        default:
            break
        }

        let total = deductions.reduce(0) { $0 + $1.points }
        let cues = deductions.sorted { $0.points > $1.points }.map(\.cue)
        return FormReport(pose: pose, score: max(0, min(100, 100 - total)), cues: cues)
    }

    /// Elbow height above the shoulder, in torso lengths (negative means below).
    private static func elevation(_ elbow: CGPoint?, above shoulder: CGPoint, torso: CGFloat) -> CGFloat? {
        elbow.map { ($0.y - shoulder.y) / torso }
    }

    private static func points(for shortfall: CGFloat, scale: CGFloat, cap: Int) -> Int {
        max(5, min(cap, Int((shortfall * scale).rounded())))
    }

    private static func hipCenter(_ j: BodyGeometry.Joints) -> CGPoint? {
        if let lh = j[.leftHip], let rh = j[.rightHip] { return BodyGeometry.midpoint(lh, rh) }
        return j[.root]
    }
}
