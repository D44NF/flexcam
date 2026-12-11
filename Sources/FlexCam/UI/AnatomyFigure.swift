import SceneKit
import simd

/// The anatomy figure's skin mesh, rest skeleton and skin weights, built from BodyParts3D
/// (CC BY 4.0) by scripts/build_anatomy.py. Units and axes match `PoseSkeleton3D`:
/// torso lengths, origin between the shoulders, y up, z toward the front.
struct AnatomyModel {
    struct Bone {
        let name: String
        /// Joint the bone turns around.
        let head: String
        let tail: String
    }

    let joints: [String: SIMD3<Float>]
    let bones: [Bone]
    let positions: [SIMD3<Float>]
    let normals: [SIMD3<Float>]
    /// Per vertex: an index into `Muscle.allCases`, or one of the regions below.
    let regions: [UInt8]
    /// Per vertex, 0 to 255: darker in the grooves between muscles.
    let shades: [UInt8]
    /// Four per vertex.
    let boneIndices: [UInt8]
    let boneWeights: [UInt8]
    let triangles: [UInt16]

    static let skinRegion: UInt8 = 15
    static let trunksRegion: UInt8 = 16

    static let shared: AnatomyModel? = {
        guard let url = Bundle.main.url(forResource: "Anatomy", withExtension: "bin") ?? sourceURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return AnatomyModel(data: data)
    }()

    /// `swift run` and the tests have no app bundle, so they read the file from the repository.
    private static var sourceURL: URL? {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Anatomy/Anatomy.bin")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    init?(data: Data) {
        var r = Reader(data: data)
        guard r.bytes(4) == Data("FCAN".utf8), r.u32() == 1 else { return nil }
        var joints: [String: SIMD3<Float>] = [:]
        for _ in 0..<r.u32() {
            let name = r.string()
            joints[name] = r.vector()
        }
        var bones: [Bone] = []
        for _ in 0..<r.u32() {
            let name = r.string(), head = r.string(), tail = r.string()
            _ = r.string()  // parent; posing works it out from the joints
            bones.append(Bone(name: name, head: head, tail: tail))
        }
        let count = Int(r.u32())
        positions = r.vectors(count)
        normals = r.vectors(count)
        regions = r.array(count)
        shades = r.array(count)
        boneIndices = r.array(count * 4)
        boneWeights = r.array(count * 4)
        let triangleCount = Int(r.u32())
        triangles = r.u16s(triangleCount * 3)
        guard !r.failed else { return nil }
        self.joints = joints
        self.bones = bones
    }

    // MARK: Posing

    /// Where each bone ends up for the pose, as the transform of a node that sat at the bone's head
    /// joint in the rest pose. Only the pose's directions are used, so the figure keeps its own build.
    func boneTransforms(for skeleton: PoseSkeleton3D) -> [String: simd_float4x4] {
        typealias Name = PoseSkeleton3D.JointName
        let turn = simd_float3x3(skeleton.turn)
        let forward = skeleton.forward
        let front: SIMD3<Float> = [0, 0, 1]
        func j(_ name: String) -> SIMD3<Float> { joints[name]! }
        func place(_ rotation: simd_float3x3, at point: SIMD3<Float>) -> simd_float4x4 {
            simd_float4x4(columns: (SIMD4(rotation.columns.0, 0), SIMD4(rotation.columns.1, 0),
                                    SIMD4(rotation.columns.2, 0), SIMD4(point, 1)))
        }
        /// The pose's limb on the screen side where this rest limb lands once the body turns:
        /// facing away, the athlete's right arm is on the image's right.
        func target(_ rest: SIMD3<Float>, _ right: Name, _ left: Name) -> Bool {
            simd_distance(turn * rest, skeleton.joints[right]!) <= simd_distance(turn * rest, skeleton.joints[left]!)
        }

        var result = ["torso": place(turn, at: turn * j("hipMid")), "head": place(turn, at: turn * j("neck"))]
        for side in ["right", "left"] {
            let restShoulder = j("\(side)Shoulder"), restElbow = j("\(side)Elbow"), restWrist = j("\(side)Wrist")
            let onRight = target(restShoulder, .rightShoulder, .leftShoulder)
            let ts = skeleton.joints[onRight ? .rightShoulder : .leftShoulder]!
            let te = skeleton.joints[onRight ? .rightElbow : .leftElbow]!
            let tw = skeleton.joints[onRight ? .rightWrist : .leftWrist]!
            // The elbow folds toward the front at rest; in the pose, toward where the forearm points.
            let restUpper = Self.frame(restElbow - restShoulder, toward: front)
            // Athletes turn a flexed biceps partly toward the judges, so it doesn't just point at the ceiling.
            let bulge = PoseSkeleton3D.flexSide(from: ts, to: te, next: tw, forward: forward) + forward * 0.6
            let upper = Self.frame(te - ts, toward: bulge)
            let upperTurn = upper * restUpper.transpose
            let shoulder = turn * restShoulder
            let elbow = shoulder + upperTurn * (restElbow - restShoulder)
            // The forearm swings around the elbow's hinge, the upper arm's x axis.
            let restFore = Self.frame(restWrist - restElbow, toward: simd_cross(restUpper.columns.0, restWrist - restElbow))
            let fore = Self.frame(tw - te, toward: simd_cross(upper.columns.0, tw - te))
            let foreTurn = fore * restFore.transpose
            let wrist = elbow + foreTurn * (restWrist - restElbow)
            result["\(side)UpperArm"] = place(upperTurn, at: shoulder)
            result["\(side)Forearm"] = place(foreTurn, at: elbow)
            result["\(side)Hand"] = place(foreTurn, at: wrist)

            let restHip = j("\(side)Hip"), restKnee = j("\(side)Knee"), restAnkle = j("\(side)Ankle")
            let hipOnRight = target(restHip, .rightHip, .leftHip)
            let th = skeleton.joints[hipOnRight ? .rightHip : .leftHip]!
            let tk = skeleton.joints[hipOnRight ? .rightKnee : .leftKnee]!
            let ta = skeleton.joints[hipOnRight ? .rightAnkle : .leftAnkle]!
            let thighTurn = Self.frame(tk - th, toward: forward) * Self.frame(restKnee - restHip, toward: front).transpose
            let hip = turn * restHip
            let knee = hip + thighTurn * (restKnee - restHip)
            let shinTurn = Self.frame(ta - tk, toward: forward) * Self.frame(restAnkle - restKnee, toward: front).transpose
            let ankle = knee + shinTurn * (restAnkle - restKnee)
            result["\(side)Thigh"] = place(thighTurn, at: hip)
            result["\(side)Shin"] = place(shinTurn, at: knee)
            result["\(side)Foot"] = place(shinTurn, at: ankle)
        }
        return result
    }

    /// Columns x, y, z with y along `y` and z as close to `toward` as it can be.
    static func frame(_ y: SIMD3<Float>, toward z: SIMD3<Float>) -> simd_float3x3 {
        let y = simd_normalize(y)
        var z = z - simd_dot(z, y) * y
        if simd_length(z) < 1e-4 { z = simd_cross(y, abs(y.x) < 0.9 ? [1, 0, 0] : [0, 1, 0]) }
        z = simd_normalize(z)
        return simd_float3x3(columns: (simd_cross(y, z), y, z))
    }

    // MARK: Colors

    /// Light gray like an anatomy chart, the flexed muscles red, the trunks near black.
    func colors(flexed: Set<Muscle>) -> [SIMD4<Float>] {
        let muscles = Muscle.allCases
        return zip(regions, shades).map { region, shade in
            let base: SIMD3<Float>
            if Int(region) < muscles.count, flexed.contains(muscles[Int(region)]) {
                base = [0.78, 0.07, 0.05]
            } else if region == Self.trunksRegion {
                base = [0.02, 0.02, 0.025]
            } else {
                base = [0.4, 0.41, 0.43]
            }
            // Half the baked groove depth; at full strength the many small muscles read as marbling.
            return SIMD4(base * (1 - (1 - Float(shade) / 255) * 0.5), 1)
        }
    }

    // MARK: Skinning

    /// The skin posed by `transforms`. Where a joint blends two bones, linear blending (SceneKit's)
    /// collapses a raised arm's shoulder into a flat web and dual quaternions balloon it outward;
    /// half of each keeps it about its real size.
    func skin(_ transforms: [String: simd_float4x4], fists: Bool) -> (positions: [SIMD3<Float>], normals: [SIMD3<Float>]) {
        var rest = (positions: positions, normals: normals)
        if fists { clench(&rest) }
        let rigid: [(rotation: simd_float3x3, real: simd_quatf, translation: SIMD3<Float>, dual: simd_quatf)] = bones.map { bone in
            let m = transforms[bone.name]!
            let rotation = simd_float3x3(columns: (m.columns.0.xyz, m.columns.1.xyz, m.columns.2.xyz))
            let real = simd_quatf(rotation)
            let t = m.columns.3.xyz - rotation * joints[bone.head]!
            return (rotation, real, t, simd_quatf(ix: t.x, iy: t.y, iz: t.z, r: 0) * real * 0.5)
        }
        var posed = rest
        for v in positions.indices {
            let p = rest.positions[v], n = rest.normals[v]
            var real = simd_quatf(vector: .zero), offset = simd_quatf(vector: .zero)
            var linear = SIMD3<Float>.zero, linearNormal = SIMD3<Float>.zero
            let first = rigid[Int(boneIndices[v * 4])].real
            for k in 0..<4 where boneWeights[v * 4 + k] > 0 {
                let bone = rigid[Int(boneIndices[v * 4 + k])]
                let w = Float(boneWeights[v * 4 + k]) / 255
                linear += (bone.rotation * p + bone.translation) * w
                linearNormal += bone.rotation * n * w
                // Both signs of a quaternion are the same turn; blend along the short way.
                let signed = simd_dot(bone.real, first) < 0 ? -w : w
                real.vector += bone.real.vector * signed
                offset.vector += bone.dual.vector * signed
            }
            let length = simd_length(real.vector)
            real.vector /= length
            offset.vector /= length
            let dualQuaternion = real.act(p) + (offset * real.conjugate).imag * 2
            posed.positions[v] = (linear / simd_reduce_add(boneWeight(v)) + dualQuaternion) / 2
            posed.normals[v] = simd_normalize(simd_normalize(linearNormal) + real.act(n))
        }
        return posed
    }

    /// The vertex's four weights; they add up to about 1, give or take the file's rounding.
    private func boneWeight(_ v: Int) -> SIMD4<Float> {
        SIMD4(Float(boneWeights[v * 4]), Float(boneWeights[v * 4 + 1]), Float(boneWeights[v * 4 + 2]), Float(boneWeights[v * 4 + 3])) / 255
    }

    /// Curls the fingers into fists. The rest hands hang open with the palms forward, so each finger
    /// rolls toward the front, around the knuckles' line, the way a bend deformer rolls a strip.
    private func clench(_ mesh: inout (positions: [SIMD3<Float>], normals: [SIMD3<Float>])) {
        for side in ["right", "left"] {
            guard let hand = bones.firstIndex(where: { $0.name == "\(side)Hand" }),
                  let wrist = joints["\(side)Wrist"], let tip = joints["\(side)HandTip"] else { continue }
            let axis = simd_normalize(tip - wrist)
            let palm = Self.frame(axis, toward: [0, 0, 1]).columns.2
            let length = simd_distance(tip, wrist)
            let knuckles = length * 0.58
            let fingers = mesh.positions.indices.filter { Int(boneIndices[$0 * 4]) == hand }
            let reach = fingers.map { simd_dot(mesh.positions[$0] - wrist, axis) }.max() ?? length
            // About 250 degrees from the knuckles to the fingertips, like a closed fist.
            let radius = (reach - knuckles) / 4.4
            for v in fingers {
                let d = mesh.positions[v] - wrist
                let along = simd_dot(d, axis)
                guard along > knuckles else { continue }
                let height = simd_dot(d, palm)
                let angle = (along - knuckles) / radius
                let distance = radius - height
                let lateral = d - along * axis - height * palm
                mesh.positions[v] = wrist + lateral + axis * (knuckles + distance * sin(angle)) + palm * (radius - distance * cos(angle))
                let n = mesh.normals[v]
                let a = simd_dot(n, axis), b = simd_dot(n, palm)
                mesh.normals[v] = n - a * axis - b * palm + axis * (a * cos(angle) - b * sin(angle)) + palm * (a * sin(angle) + b * cos(angle))
            }
        }
    }

    // MARK: Scene

    /// The figure, posed, with the pose's muscles in red.
    func node(for pose: BodybuildingPose) -> SCNNode {
        let skeleton = PoseSkeleton3D(pose: pose)
        let posed = skin(boneTransforms(for: skeleton), fists: skeleton.fists)
        let colorData = colors(flexed: Set(pose.muscles)).withUnsafeBufferPointer { Data(buffer: $0) }
        let geometry = SCNGeometry(sources: [
            SCNGeometrySource(vertices: posed.positions.map { SCNVector3($0.x, $0.y, $0.z) }),
            SCNGeometrySource(normals: posed.normals.map { SCNVector3($0.x, $0.y, $0.z) }),
            SCNGeometrySource(data: colorData, semantic: .color, vectorCount: positions.count, usesFloatComponents: true,
                              componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0, dataStride: 16),
        ], elements: [SCNGeometryElement(indices: triangles, primitiveType: .triangles)])
        let material = SCNMaterial()
        material.lightingModel = .blinn
        material.diffuse.contents = NSColor.white
        material.specular.contents = NSColor(white: 0.2, alpha: 1)
        material.shininess = 25
        geometry.firstMaterial = material
        let body = SCNNode(geometry: geometry)
        body.name = "anatomy"
        return body
    }
}

private extension SIMD4 where Scalar == Float {
    var xyz: SIMD3<Float> { SIMD3(x, y, z) }
}

/// Reads the little-endian file scripts/build_anatomy.py writes.
private struct Reader {
    let data: Data
    var offset = 0
    var failed = false

    mutating func bytes(_ count: Int) -> Data {
        guard !failed, offset + count <= data.count else {
            failed = true
            return Data()
        }
        defer { offset += count }
        return data.subdata(in: data.startIndex + offset ..< data.startIndex + offset + count)
    }

    mutating func u32() -> UInt32 { bytes(4).withUnsafeBytes { $0.count == 4 ? UInt32(littleEndian: $0.loadUnaligned(as: UInt32.self)) : 0 } }
    mutating func f32() -> Float { Float(bitPattern: u32()) }
    mutating func vector() -> SIMD3<Float> { SIMD3(f32(), f32(), f32()) }
    mutating func array(_ count: Int) -> [UInt8] { [UInt8](bytes(count)) }

    mutating func u16s(_ count: Int) -> [UInt16] {
        bytes(count * 2).withUnsafeBytes { raw in (0..<raw.count / 2).map { UInt16(littleEndian: raw.loadUnaligned(fromByteOffset: $0 * 2, as: UInt16.self)) } }
    }

    mutating func vectors(_ count: Int) -> [SIMD3<Float>] {
        bytes(count * 12).withUnsafeBytes { raw in
            (0..<raw.count / 12).map { i in
                func f(_ k: Int) -> Float { Float(bitPattern: UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: i * 12 + k * 4, as: UInt32.self))) }
                return SIMD3(f(0), f(1), f(2))
            }
        }
    }

    mutating func string() -> String {
        let length = Int(bytes(1).first ?? 0)
        return String(decoding: bytes(length), as: UTF8.self)
    }
}
