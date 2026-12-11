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

    func testCleanDoubleBicepsScoresFull() {
        let report = FormCoach.assess(frontDoubleBiceps(), frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertEqual(report.score, 100)
        XCTAssertEqual(report.cues, [])
    }

    func testDroppedLeftElbowAsksToRaiseIt() {
        let report = FormCoach.assess(frontDoubleBiceps(leftElbowY: 620), frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertEqual(report.cues.first, .raiseElbow(.left))
        XCTAssertLessThan(report.score, 85, "A clearly dropped elbow shouldn't reach the default threshold")
    }

    func testBothElbowsLowAsksToRaiseBoth() {
        let report = FormCoach.assess(frontDoubleBiceps(leftElbowY: 600, rightElbowY: 610), frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertEqual(report.cues.first, .raiseElbow(.both))
    }

    func testForearmsPointingDownAskToRaiseTheFists() {
        let report = FormCoach.assess(frontDoubleBiceps(wristY: 540), frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertEqual(report.cues.first, .raiseFist(.both))
    }

    func testNarrowLatSpreadAsksToTakeTheElbowsWider() {
        var joints = frontDoubleBiceps()
        joints[.leftElbow] = CGPoint(x: 370, y: 520)
        joints[.rightElbow] = CGPoint(x: 630, y: 520)
        joints[.leftWrist] = CGPoint(x: 430, y: 430)
        joints[.rightWrist] = CGPoint(x: 570, y: 430)
        let report = FormCoach.assess(joints, frameSize: frame, target: .frontLatSpread)
        XCTAssertEqual(report.cues.first, .elbowOut(.both))
    }

    func testOneSidedPoseCountsWithEitherArm() {
        var rightFlexed = frontDoubleBiceps()
        rightFlexed[.rightElbow] = CGPoint(x: 729, y: 565)
        rightFlexed[.rightWrist] = CGPoint(x: 579, y: 445)
        let first = FormCoach.assess(rightFlexed, frameSize: frame, target: .frontSingleBiceps)

        var leftFlexed = frontDoubleBiceps()
        leftFlexed[.leftElbow] = CGPoint(x: 271, y: 565)
        leftFlexed[.leftWrist] = CGPoint(x: 421, y: 445)
        let second = FormCoach.assess(leftFlexed, frameSize: frame, target: .frontSingleBiceps)

        XCTAssertGreaterThanOrEqual(first.score, 95)
        XCTAssertGreaterThanOrEqual(second.score, 95)
        XCTAssertNotEqual(first.mirrored, second.mirrored, "The ghost should turn to the side the athlete flexes")
    }

    func testFacingTheWrongWayAsksToTurn() {
        let report = FormCoach.assess(frontDoubleBiceps(), frameSize: frame, target: .sideChest)
        XCTAssertTrue(report.cues.contains(.turnSideways))
        XCTAssertLessThan(report.score, 70)
    }

    func testSeatedAtADeskNeedsNoHipsOrFeet() {
        var joints = frontDoubleBiceps()
        for name: VNHumanBodyPoseObservation.JointName in [.leftHip, .rightHip, .leftAnkle, .rightAnkle] {
            joints[name] = nil
        }
        let report = FormCoach.assess(joints, frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertEqual(report.cues, [])
        XCTAssertEqual(report.score, 100)
    }

    func testArmOutsideTheFrameAsksToMoveBack() {
        var joints = frontDoubleBiceps()
        joints[.rightElbow] = nil
        joints[.rightWrist] = nil
        let report = FormCoach.assess(joints, frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertEqual(report.cues, [.stepBack])
        XCTAssertEqual(report.score, 85)
    }

    func testOffCenterAsksToMove() {
        let shifted = frontDoubleBiceps().mapValues { CGPoint(x: $0.x - 300, y: $0.y) }
        let report = FormCoach.assess(shifted, frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertTrue(report.cues.contains(.moveToCenter))
    }

    func testNoArmsCapsTheScoreAndAsksForThePose() {
        var joints = frontDoubleBiceps()
        for name: VNHumanBodyPoseObservation.JointName in [.leftElbow, .rightElbow, .leftWrist, .rightWrist] {
            joints[name] = nil
        }
        let report = FormCoach.assess(joints, frameSize: frame, target: .frontDoubleBiceps)
        XCTAssertLessThanOrEqual(report.score, 40)
        XCTAssertEqual(report.cues.last, .hitPose)
    }
}
