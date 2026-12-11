import SceneKit
import XCTest
@testable import FlexCam

final class PoseSkeleton3DTests: XCTestCase {
    func testSeenStraightOnTheArmsMatchTheFigure() {
        for pose in BodybuildingPose.allCases {
            let figure = PoseFigure.figure(for: pose)
            let skeleton = PoseSkeleton3D(pose: pose)
            for name in [PoseSkeleton3D.JointName.rightElbow, .rightWrist, .leftElbow, .leftWrist] {
                XCTAssertEqual(CGFloat(skeleton.joints[name]!.x), figure.joints[name]!.x, accuracy: 0.001, "\(pose) \(name)")
                XCTAssertEqual(CGFloat(skeleton.joints[name]!.y), figure.joints[name]!.y, accuracy: 0.001, "\(pose) \(name)")
            }
        }
    }

    func testArmsKeepARealLength() {
        for pose in BodybuildingPose.allCases {
            let j = PoseSkeleton3D(pose: pose).joints
            for (shoulder, elbow, wrist) in [(j[.rightShoulder]!, j[.rightElbow]!, j[.rightWrist]!), (j[.leftShoulder]!, j[.leftElbow]!, j[.leftWrist]!)] {
                XCTAssertGreaterThanOrEqual(simd_distance(shoulder, elbow), PoseSkeleton3D.upperArm - 0.001, "\(pose) upper arm")
                XCTAssertGreaterThanOrEqual(simd_distance(elbow, wrist), PoseSkeleton3D.forearm - 0.001, "\(pose) forearm")
            }
        }
    }

    func testMostMuscularBringsTheElbowsForward() {
        let j = PoseSkeleton3D(pose: .mostMuscular).joints
        XCTAssertGreaterThan(j[.rightElbow]!.z, 0.2)
        XCTAssertGreaterThan(j[.leftElbow]!.z, 0.2)
    }

    func testBackPosesTurnTheChestAway() {
        XCTAssertLessThan(PoseSkeleton3D(pose: .backDoubleBiceps).forward.z, -0.99)
        XCTAssertLessThan(PoseSkeleton3D(pose: .sideChest).forward.x, -0.99)
    }

    func testDoubleBicepsPeaksPointUp() {
        let skeleton = PoseSkeleton3D(pose: .frontDoubleBiceps)
        let j = skeleton.joints
        let bulge = PoseSkeleton3D.flexSide(from: j[.rightShoulder]!, to: j[.rightElbow]!, next: j[.rightWrist]!, forward: skeleton.forward)
        XCTAssertGreaterThan(bulge.y, 0.9)
    }

    func testOnlyThePosesMusclesAreRed() {
        let scene = Mannequin.scene(for: .backDoubleBiceps)
        var red: Set<String> = []
        var relaxed: Set<String> = []
        scene.rootNode.enumerateHierarchy { node, _ in
            guard let name = node.name, name.hasPrefix("muscle."), let color = node.geometry?.firstMaterial?.diffuse.contents as? NSColor else { return }
            let muscle = String(name.dropFirst("muscle.".count))
            if color.usingColorSpace(.sRGB)!.redComponent > color.usingColorSpace(.sRGB)!.greenComponent + 0.3 {
                red.insert(muscle)
            } else {
                relaxed.insert(muscle)
            }
        }
        XCTAssertEqual(red, Set(BodybuildingPose.backDoubleBiceps.muscles.map(\.rawValue)))
        XCTAssertEqual(red.union(relaxed), Set(Muscle.allCases.map(\.rawValue)), "Every muscle group has a pad")
    }
}
