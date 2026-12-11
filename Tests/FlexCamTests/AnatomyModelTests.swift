import simd
import XCTest
@testable import FlexCam

final class AnatomyModelTests: XCTestCase {
    private var model: AnatomyModel { AnatomyModel.shared! }

    func testTheFigureLoadsWhole() throws {
        let model = try XCTUnwrap(AnatomyModel.shared, "Resources/Anatomy/Anatomy.bin is missing or unreadable")
        let count = model.positions.count
        XCTAssertGreaterThan(count, 10_000)
        XCTAssertEqual(model.normals.count, count)
        XCTAssertEqual(model.regions.count, count)
        XCTAssertEqual(model.boneWeights.count, count * 4)
        XCTAssertEqual(model.triangles.count % 3, 0)
        XCTAssertLessThan(Int(model.triangles.max()!), count)
        XCTAssertLessThan(Int(model.boneIndices.max()!), model.bones.count)
        for muscle in Muscle.allCases.indices {
            XCTAssert(model.regions.contains(UInt8(muscle)), "No skin for \(Muscle.allCases[muscle])")
        }
    }

    func testTheFigureIsInTorsoLengths() {
        let hips = (model.joints["rightHip"]! + model.joints["leftHip"]!) / 2
        XCTAssertEqual(simd_length(hips), 1, accuracy: 0.01)
        XCTAssertEqual(simd_length(model.joints["neck"]!), 0, accuracy: 0.01)
    }

    func testDoubleBicepsRaisesTheFistsAboveTheElbows() {
        let bones = model.boneTransforms(for: PoseSkeleton3D(pose: .frontDoubleBiceps))
        for side in ["right", "left"] {
            let shoulder = bones["\(side)UpperArm"]!.columns.3
            let elbow = bones["\(side)Forearm"]!.columns.3
            let wrist = bones["\(side)Hand"]!.columns.3
            XCTAssertEqual(elbow.y, shoulder.y, accuracy: 0.15, "\(side) elbow at shoulder height")
            XCTAssertGreaterThan(wrist.y, elbow.y + 0.4, "\(side) fist up")
        }
    }

    func testPosingKeepsTheFiguresOwnArmLength() {
        let rest = simd_distance(model.joints["rightShoulder"]!, model.joints["rightElbow"]!)
        let bones = model.boneTransforms(for: PoseSkeleton3D(pose: .victoryPose))
        let posed = simd_distance(SIMD3(bones["rightUpperArm"]!.columns.3.x, bones["rightUpperArm"]!.columns.3.y, bones["rightUpperArm"]!.columns.3.z),
                                  SIMD3(bones["rightForearm"]!.columns.3.x, bones["rightForearm"]!.columns.3.y, bones["rightForearm"]!.columns.3.z))
        XCTAssertEqual(posed, rest, accuracy: 0.001)
    }

    func testOnlyThePosesMusclesAreRed() {
        let pose = BodybuildingPose.backDoubleBiceps
        let colors = model.colors(flexed: Set(pose.muscles))
        var red: Set<Muscle> = []
        for (region, color) in zip(model.regions, colors) where color.x > color.y + 0.3 {
            red.insert(Muscle.allCases[Int(region)])
        }
        XCTAssertEqual(red, Set(pose.muscles))
    }
}
