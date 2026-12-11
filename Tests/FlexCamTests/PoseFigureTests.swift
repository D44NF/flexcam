import XCTest
@testable import FlexCam

final class PoseFigureTests: XCTestCase {
    func testEveryPoseHasHumanArmLengths() {
        for pose in BodybuildingPose.allCases {
            for arm in PoseFigure.figure(for: pose).arms {
                // 2D projections may shorten a limb, never stretch it past a real arm.
                let upper = BodyGeometry.distance(arm.shoulder, arm.elbow)
                let fore = BodyGeometry.distance(arm.elbow, arm.wrist)
                XCTAssert((0.35...0.7).contains(upper), "\(pose) upper arm \(upper)")
                XCTAssert((0.3...0.7).contains(fore), "\(pose) forearm \(fore)")
            }
        }
    }

    func testBlendingKeepsArmLengthAndHitsBothEnds() {
        let target = PoseFigure.figure(for: .frontDoubleBiceps)
        let relaxed = PoseFigure.relaxed(target.facing)
        XCTAssertEqual(relaxed.blended(to: target, t: 0).joints[.rightWrist]!.x, relaxed.joints[.rightWrist]!.x, accuracy: 0.001)
        XCTAssertEqual(relaxed.blended(to: target, t: 1).joints[.rightWrist]!.y, target.joints[.rightWrist]!.y, accuracy: 0.001)

        let halfway = relaxed.blended(to: target, t: 0.5).arms[0]
        let start = BodyGeometry.distance(relaxed.arms[0].shoulder, relaxed.arms[0].elbow)
        let end = BodyGeometry.distance(target.arms[0].shoulder, target.arms[0].elbow)
        XCTAssertEqual(BodyGeometry.distance(halfway.shoulder, halfway.elbow), (start + end) / 2, accuracy: 0.001)
    }

    func testMirroringTwiceGivesTheSamePose() {
        let figure = PoseFigure.figure(for: .frontSingleBiceps)
        XCTAssertEqual(figure.mirrored.mirrored, figure)
        // The flexed arm moves to the image's other side.
        XCTAssertEqual(figure.mirrored.arms[1].wrist.x, -figure.arms[0].wrist.x, accuracy: 0.001)
    }

    func testEveryPoseIsExplainedInBothLanguages() {
        for pose in BodybuildingPose.allCases {
            for strings in [Strings.english, Strings.german] {
                let guide = strings.poseGuide(pose)
                XCTAssertFalse(guide.summary.isEmpty, "\(pose)")
                XCTAssertEqual(guide.steps.count, 4, "\(pose)")
                XCTAssertFalse(guide.tip.isEmpty, "\(pose)")
            }
            XCTAssertFalse(pose.muscles.isEmpty, "\(pose)")
        }
        XCTAssertEqual(PoseGroup.allCases.flatMap(\.poses).count, BodybuildingPose.allCases.count)
    }

    func testCalloutsFollowTheWayThePoseFaces() {
        XCTAssertEqual(Strings.english.callout(.arnoldThreeQuarterBack), "Turn around. Arnold three-quarter back")
        XCTAssertEqual(Strings.german.callout(.sideChest), "Vierteldrehung. Side chest")
        XCTAssertEqual(Strings.english.callout(.victoryPose), "Victory pose")
    }
}
