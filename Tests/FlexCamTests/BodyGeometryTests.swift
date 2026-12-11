import Vision
import XCTest
@testable import FlexCam

/// Synthetic skeleton in pixel space (y up): shoulders at y 700, hips at y 400, so the torso is 300 px.
final class BodyGeometryTests: XCTestCase {
    private let standing: BodyGeometry.Joints = [
        .nose: CGPoint(x: 500, y: 820),
        .neck: CGPoint(x: 500, y: 720),
        .leftShoulder: CGPoint(x: 400, y: 700), .rightShoulder: CGPoint(x: 600, y: 700),
        .leftElbow: CGPoint(x: 390, y: 540), .rightElbow: CGPoint(x: 610, y: 540),
        .leftWrist: CGPoint(x: 380, y: 380), .rightWrist: CGPoint(x: 620, y: 380),
        .leftHip: CGPoint(x: 440, y: 400), .rightHip: CGPoint(x: 560, y: 400),
        .leftKnee: CGPoint(x: 440, y: 220), .rightKnee: CGPoint(x: 560, y: 220),
    ]

    func testTorsoLengthIgnoresArms() {
        XCTAssertEqual(BodyGeometry.torsoLength(standing), 300)
    }

    func testMovingOneArmCountsAsMotion() {
        var later = standing
        later[.leftElbow] = CGPoint(x: 270, y: 700)
        later[.leftWrist] = CGPoint(x: 260, y: 880)
        let motion = BodyGeometry.motion(from: standing, to: later, seconds: 0.5, torso: 300)
        XCTAssertGreaterThan(motion ?? 0, 0.6, "Raising one arm is a pose change")
    }

    func testOneGlitchyJointDoesNotCountAsMotion() {
        var later = standing
        later[.rightWrist] = CGPoint(x: 900, y: 900)
        for name in later.keys where name != .rightWrist {
            later[name]!.x += 2  // tremor
        }
        let motion = BodyGeometry.motion(from: standing, to: later, seconds: 0.5, torso: 300)
        XCTAssertLessThan(motion ?? 1, 0.15, "A single jumping joint shouldn't break a held pose")
    }

    func testRaisedArmIsASignalButDoubleBicepsIsNot() {
        var raised = standing
        raised[.rightElbow] = CGPoint(x: 640, y: 900)
        raised[.rightWrist] = CGPoint(x: 650, y: 1080)
        XCTAssertTrue(BodyGeometry.handRaised(raised))

        var doubleBiceps = standing
        doubleBiceps[.leftElbow] = CGPoint(x: 270, y: 700)
        doubleBiceps[.rightElbow] = CGPoint(x: 730, y: 700)
        doubleBiceps[.leftWrist] = CGPoint(x: 260, y: 880)
        doubleBiceps[.rightWrist] = CGPoint(x: 740, y: 880)
        XCTAssertFalse(BodyGeometry.handRaised(doubleBiceps))
    }

    func testPoseVoteNeedsAMajority() {
        var vote = PoseVote()
        XCTAssertNil(vote.add(.frontDoubleBiceps))
        XCTAssertNil(vote.add(nil))
        XCTAssertNil(vote.add(.frontDoubleBiceps))
        XCTAssertEqual(vote.add(.frontDoubleBiceps), .frontDoubleBiceps)
        // One flicker doesn't drop a held pose.
        XCTAssertEqual(vote.add(.mostMuscular), .frontDoubleBiceps)
    }

    func testDoubleBicepsWithOneHiddenFist() {
        var joints = standing
        joints[.leftElbow] = CGPoint(x: 270, y: 700)
        joints[.rightElbow] = CGPoint(x: 730, y: 700)
        joints[.leftWrist] = CGPoint(x: 260, y: 880)
        joints[.rightWrist] = nil
        XCTAssertEqual(PoseClassifier.classify(joints), .frontDoubleBiceps)
    }
}
