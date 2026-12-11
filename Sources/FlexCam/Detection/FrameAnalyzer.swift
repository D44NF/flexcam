import CoreImage
import Vision

enum DetectionKind: Equatable {
    case hands, body
}

struct DetectionSample {
    var personInView = false
    var upperBodyInFrame = false
    var peaceSign = false
    var handRaised = false
    /// Torso lengths per second over the last half second; nil until enough history exists.
    var motion: Double?
    var pose: BodybuildingPose?
    /// Body joints in pixel space (y up) of a `frameSize` frame, for coaching and the skeleton overlay.
    var joints: BodyGeometry.Joints = [:]
    var frameSize: CGSize = .zero
}

/// Runs Vision on frames from the detection camera. Called on capture queues;
/// frames arriving while an analysis is in flight are dropped.
final class FrameAnalyzer: @unchecked Sendable {
    private let lock = NSLock()
    private var _kind: DetectionKind?
    private var _onSample: (@MainActor (DetectionSample) -> Void)?

    private let processLock = NSLock()
    private var lastKind: DetectionKind?
    private var lastAnalysis: CFAbsoluteTime = 0
    private var history: [(time: CFAbsoluteTime, joints: BodyGeometry.Joints)] = []

    private let interval: CFAbsoluteTime = 0.1
    private let motionWindow: CFAbsoluteTime = 0.5
    private let bodyRequest = VNDetectHumanBodyPoseRequest()

    var kind: DetectionKind? {
        get { lock.withLock { _kind } }
        set { lock.withLock { _kind = newValue } }
    }

    var onSample: (@MainActor (DetectionSample) -> Void)? {
        get { lock.withLock { _onSample } }
        set { lock.withLock { _onSample = newValue } }
    }

    func process(_ buffer: CVPixelBuffer) {
        guard let kind, processLock.try() else { return }
        defer { processLock.unlock() }

        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastAnalysis >= interval else { return }
        lastAnalysis = now
        if kind != lastKind {
            history.removeAll()
            lastKind = kind
        }

        let size = CGSize(width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer))
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up)
        var sample = DetectionSample(frameSize: size)
        analyzeBody(handler, size: size, at: now, into: &sample)
        if kind == .hands { analyzeHands(handler, size: size, into: &sample) }

        guard let onSample else { return }
        Task { @MainActor in onSample(sample) }
    }

    // MARK: Body

    private func analyzeBody(_ handler: VNImageRequestHandler, size: CGSize, at time: CFAbsoluteTime, into sample: inout DetectionSample) {
        try? handler.perform([bodyRequest])
        let bodies = (bodyRequest.results ?? []).map { body -> BodyGeometry.Joints in
            let points = (try? body.recognizedPoints(.all)) ?? [:]
            return points.compactMapValues { p in
                p.confidence > 0.3 ? CGPoint(x: p.location.x * size.width, y: p.location.y * size.height) : nil
            }
        }
        guard let joints = bodies.max(by: { $0.count < $1.count }), joints.count >= 5 else {
            history.removeAll()
            return
        }
        sample.joints = joints
        sample.personInView = true
        sample.upperBodyInFrame = BodyGeometry.upperBodyInFrame(joints, frameSize: size)
        sample.handRaised = BodyGeometry.handRaised(joints)
        sample.pose = PoseClassifier.classify(joints)

        if let last = history.last, time - last.time > 0.6 { history.removeAll() }
        history.append((time, joints))
        history.removeAll { time - $0.time > 1.2 }
        if let torso = BodyGeometry.torsoLength(joints),
           let reference = history.last(where: { time - $0.time >= motionWindow }) {
            sample.motion = BodyGeometry.motion(from: reference.joints, to: joints, seconds: time - reference.time, torso: torso)
        }
    }

    // MARK: Peace sign

    /// Looks for hands around each wrist the body pass found, so small hands at full-body
    /// distance get enough pixels. Falls back to the whole frame when no wrist is visible.
    private func analyzeHands(_ handler: VNImageRequestHandler, size: CGSize, into sample: inout DetectionSample) {
        let j = sample.joints
        let torso = BodyGeometry.torsoLength(j) ?? size.height * 0.25
        let side = max(torso * 0.9, size.height * 0.12)
        let arms = [(j[.leftWrist], j[.leftElbow]), (j[.rightWrist], j[.rightElbow])]
        let regions = arms.compactMap { wrist, elbow -> CGRect? in
            guard var center = wrist else { return nil }
            // The hand continues past the wrist along the forearm, so center the square on it.
            if let elbow {
                let forearm = max(BodyGeometry.distance(center, elbow), 1)
                center.x += (center.x - elbow.x) / forearm * torso * 0.18
                center.y += (center.y - elbow.y) / forearm * torso * 0.18
            }
            let square = CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
                .intersection(CGRect(origin: .zero, size: size))
            guard !square.isNull, square.width > 8, square.height > 8 else { return nil }
            return square
        }

        for region in regions.isEmpty ? [CGRect(origin: .zero, size: size)] : regions {
            let request = VNDetectHumanHandPoseRequest()
            request.maximumHandCount = 1
            request.regionOfInterest = CGRect(
                x: region.minX / size.width, y: region.minY / size.height,
                width: region.width / size.width, height: region.height / size.height
            )
            try? handler.perform([request])
            for hand in request.results ?? [] {
                sample.personInView = true
                if Self.isPeaceSign(hand, in: region.size) { sample.peaceSign = true }
            }
        }
    }

    private static func isPeaceSign(_ hand: VNHumanHandPoseObservation, in size: CGSize) -> Bool {
        guard let points = try? hand.recognizedPoints(.all) else { return false }
        func point(_ name: VNHumanHandPoseObservation.JointName) -> CGPoint? {
            guard let p = points[name], p.confidence > 0.3 else { return nil }
            // Pixel space, so finger distances aren't skewed by the region's aspect ratio.
            return CGPoint(x: p.location.x * size.width, y: p.location.y * size.height)
        }
        guard let wrist = point(.wrist) else { return false }
        // A finger is extended when its tip is clearly farther from the wrist than its middle joint.
        func extended(_ tip: VNHumanHandPoseObservation.JointName, _ pip: VNHumanHandPoseObservation.JointName) -> Bool? {
            guard let t = point(tip), let j = point(pip) else { return nil }
            return BodyGeometry.distance(t, wrist) > BodyGeometry.distance(j, wrist) * 1.15
        }
        guard extended(.indexTip, .indexPIP) == true, extended(.middleTip, .middlePIP) == true else { return false }
        // Curled fingers are often low-confidence, so "unknown" counts as folded.
        return extended(.ringTip, .ringPIP) != true && extended(.littleTip, .littlePIP) != true
    }
}
