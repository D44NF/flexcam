import Vision
import XCTest
@testable import FlexCam

/// Synthetic skeletons in pixel space (y up): shoulders at y 700, hips at y 400, shoulders 200 px apart.
final class PoseClassifierTests: XCTestCase {
    private func body(
        elbows: (CGPoint, CGPoint),
        wrists: (CGPoint, CGPoint)?,
        shoulders: (CGPoint, CGPoint) = (CGPoint(x: 400, y: 700), CGPoint(x: 600, y: 700)),
        facingCamera: Bool = true
    ) -> PoseClassifier.Joints {
        var joints: PoseClassifier.Joints = [
            .leftShoulder: shoulders.0, .rightShoulder: shoulders.1,
            .leftHip: CGPoint(x: 440, y: 400), .rightHip: CGPoint(x: 560, y: 400),
            .leftElbow: elbows.0, .rightElbow: elbows.1,
        ]
        if let wrists {
            joints[.leftWrist] = wrists.0
            joints[.rightWrist] = wrists.1
        }
        if facingCamera { joints[.nose] = CGPoint(x: 500, y: 800) }
        return joints
    }

    func testFrontDoubleBiceps() {
        let joints = body(elbows: (CGPoint(x: 270, y: 700), CGPoint(x: 730, y: 700)),
                          wrists: (CGPoint(x: 260, y: 880), CGPoint(x: 740, y: 880)))
        XCTAssertEqual(PoseClassifier.classify(joints), .frontDoubleBiceps)
    }

    func testBackDoubleBicepsWhenFaceIsHidden() {
        let joints = body(elbows: (CGPoint(x: 270, y: 700), CGPoint(x: 730, y: 700)),
                          wrists: (CGPoint(x: 260, y: 880), CGPoint(x: 740, y: 880)),
                          facingCamera: false)
        XCTAssertEqual(PoseClassifier.classify(joints), .backDoubleBiceps)
    }

    func testAbsAndThighs() {
        let joints = body(elbows: (CGPoint(x: 280, y: 760), CGPoint(x: 720, y: 760)),
                          wrists: (CGPoint(x: 470, y: 820), CGPoint(x: 530, y: 820)))
        XCTAssertEqual(PoseClassifier.classify(joints), .absAndThighs)
    }

    func testFrontLatSpread() {
        let joints = body(elbows: (CGPoint(x: 250, y: 520), CGPoint(x: 750, y: 520)),
                          wrists: (CGPoint(x: 430, y: 430), CGPoint(x: 570, y: 430)))
        XCTAssertEqual(PoseClassifier.classify(joints), .frontLatSpread)
    }

    func testMostMuscular() {
        let joints = body(elbows: (CGPoint(x: 300, y: 560), CGPoint(x: 700, y: 560)),
                          wrists: (CGPoint(x: 480, y: 500), CGPoint(x: 520, y: 500)))
        XCTAssertEqual(PoseClassifier.classify(joints), .mostMuscular)
    }

    func testFrontRelaxed() {
        let joints = body(elbows: (CGPoint(x: 390, y: 540), CGPoint(x: 610, y: 540)),
                          wrists: (CGPoint(x: 380, y: 380), CGPoint(x: 620, y: 380)))
        XCTAssertEqual(PoseClassifier.classify(joints), .frontRelaxed)
    }

    func testSideChest() {
        let joints = body(elbows: (CGPoint(x: 470, y: 560), CGPoint(x: 560, y: 560)),
                          wrists: (CGPoint(x: 560, y: 520), CGPoint(x: 570, y: 530)),
                          shoulders: (CGPoint(x: 490, y: 700), CGPoint(x: 530, y: 700)))
        XCTAssertEqual(PoseClassifier.classify(joints), .sideChest)
    }

    func testSeatedDoubleBicepsWithoutHips() {
        var joints = body(elbows: (CGPoint(x: 270, y: 700), CGPoint(x: 730, y: 700)),
                          wrists: (CGPoint(x: 260, y: 880), CGPoint(x: 740, y: 880)))
        joints[.leftHip] = nil
        joints[.rightHip] = nil
        XCTAssertEqual(PoseClassifier.classify(joints), .frontDoubleBiceps)
    }

    func testSeatedLatSpreadWithHandsBelowTheDesk() {
        var joints = body(elbows: (CGPoint(x: 250, y: 560), CGPoint(x: 750, y: 560)), wrists: nil)
        joints[.leftHip] = nil
        joints[.rightHip] = nil
        XCTAssertEqual(PoseClassifier.classify(joints), .frontLatSpread)
    }

    func testArmsRestingOnADeskAreNoLatSpread() {
        var joints = body(elbows: (CGPoint(x: 380, y: 500), CGPoint(x: 620, y: 500)), wrists: nil)
        joints[.leftHip] = nil
        joints[.rightHip] = nil
        XCTAssertNil(PoseClassifier.classify(joints))
    }

    func testUnclearPoseGetsNoLabel() {
        // One arm up, one arm down: not a mandatory pose.
        let joints = body(elbows: (CGPoint(x: 270, y: 700), CGPoint(x: 610, y: 540)),
                          wrists: (CGPoint(x: 260, y: 880), CGPoint(x: 620, y: 380)))
        XCTAssertNil(PoseClassifier.classify(joints))
    }
}
