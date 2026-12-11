import Vision
import XCTest
@testable import FlexCam

/// Full-body synthetic skeleton in a 1000×1000 frame (y up): torso 300 px, shoulders 200 px apart.
final class FormCoachTests: XCTestCase {
    private let frame = CGSize(width: 1000, height: 1000)

    private func frontDoubleBiceps(leftElbowY: CGFloat = 710, rightElbowY: CGFloat = 710, wristY: CGFloat = 880) -> BodyGeometry.Joints {
        [
            .nose: CGPoint(x: 500, y: 820), .neck: CGPoint(x: 500, y: 720),
            .leftShoulder: CGPoint(x: 400, y: 700), .rightShoulder: CGPoint(x: 600, y: 700),
            .leftElbow: CGPoint(x: 270, y: leftElbowY), .rightElbow: CGPoint(x: 730, y: rightElbowY),
            .leftWrist: CGPoint(x: 260, y: wristY), .rightWrist: CGPoint(x: 740, y: wristY),
            .leftHip: CGPoint(x: 440, y: 400), .rightHip: CGPoint(x: 560, y: 400),
            .leftAnkle: CGPoint(x: 440, y: 60), .rightAnkle: CGPoint(x: 560, y: 60),
        ]
    }

    func testCleanDoubleBicepsScoresHighWithoutCues() {
        let report = FormCoach.assess(frontDoubleBiceps(), frameSize: frame, pose: .frontDoubleBiceps)
        XCTAssertEqual(report.score, 100)
        XCTAssertEqual(report.cues, [])
    }

    func testDroppedLeftElbowAsksToRaiseIt() {
        let report = FormCoach.assess(frontDoubleBiceps(leftElbowY: 620), frameSize: frame, pose: .frontDoubleBiceps)
        XCTAssertEqual(report.cues.first, .raiseLeftElbow)
        XCTAssertLessThan(report.score, 90)
    }

    func testBothElbowsLowAsksToRaiseBoth() {
        let report = FormCoach.assess(frontDoubleBiceps(leftElbowY: 600, rightElbowY: 610), frameSize: frame, pose: .frontDoubleBiceps)
        XCTAssertEqual(report.cues.first, .raiseElbows)
    }

    func testLowFistsAskForAHigherPeak() {
        let report = FormCoach.assess(frontDoubleBiceps(wristY: 760), frameSize: frame, pose: .frontDoubleBiceps)
        XCTAssertTrue(report.cues.contains(.fistsHigher))
    }

    func testSeatedAtADeskNeedsNoHipsOrFeet() {
        var joints = frontDoubleBiceps()
        for name: VNHumanBodyPoseObservation.JointName in [.leftHip, .rightHip, .leftAnkle, .rightAnkle] {
            joints[name] = nil
        }
        let report = FormCoach.assess(joints, frameSize: frame, pose: .frontDoubleBiceps)
        XCTAssertEqual(report.cues, [])
        XCTAssertEqual(report.score, 100)
    }

    func testArmOutsideTheFrameAsksToMoveBack() {
        var joints = frontDoubleBiceps()
        joints[.rightElbow] = nil
        joints[.rightWrist] = nil
        let report = FormCoach.assess(joints, frameSize: frame, pose: .frontDoubleBiceps)
        XCTAssertEqual(report.cues, [.stepBack])
        XCTAssertEqual(report.score, 85)
    }

    func testOffCenterAsksToMove() {
        let shifted = frontDoubleBiceps().mapValues { CGPoint(x: $0.x - 300, y: $0.y) }
        let report = FormCoach.assess(shifted, frameSize: frame, pose: .frontDoubleBiceps)
        XCTAssertTrue(report.cues.contains(.moveToCenter))
    }

    func testNarrowLatSpreadAsksToFlare() {
        var joints = frontDoubleBiceps()
        joints[.leftElbow] = CGPoint(x: 370, y: 520)
        joints[.rightElbow] = CGPoint(x: 630, y: 520)
        joints[.leftWrist] = CGPoint(x: 430, y: 430)
        joints[.rightWrist] = CGPoint(x: 570, y: 430)
        let report = FormCoach.assess(joints, frameSize: frame, pose: .frontLatSpread)
        XCTAssertEqual(report.cues.first, .flareLats)
    }

    func testNoPoseCapsTheScoreAndAsksForAPose() {
        let report = FormCoach.assess(frontDoubleBiceps(), frameSize: frame, pose: nil)
        XCTAssertNil(report.pose)
        XCTAssertLessThanOrEqual(report.score, 40)
        XCTAssertEqual(report.cues.last, .hitPose)
    }
}
