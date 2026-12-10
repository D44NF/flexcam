import CoreImage
import Vision

enum DetectionKind: Equatable {
    case hands, body
}

struct DetectionSample {
    var personInView = false
    var feetInView = false
    var peaceSign = false
    /// Mean joint movement in body sizes per second; nil when no body is visible.
    var motion: Double?
    var pose: BodybuildingPose?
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
    private var previousBody: (joints: PoseClassifier.Joints, time: CFAbsoluteTime)?

    private let interval: CFAbsoluteTime = 0.1
    private let handRequest: VNDetectHumanHandPoseRequest = {
        let request = VNDetectHumanHandPoseRequest()
        request.maximumHandCount = 2
        return request
    }()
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
            previousBody = nil
            lastKind = kind
        }

        var sample = DetectionSample()
        switch kind {
        case .hands: analyzeHands(buffer, into: &sample)
        case .body: analyzeBody(buffer, at: now, into: &sample)
        }

        guard let onSample else { return }
        Task { @MainActor in onSample(sample) }
    }

    // MARK: Peace sign

    private func analyzeHands(_ buffer: CVPixelBuffer, into sample: inout DetectionSample) {
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up)
        try? handler.perform([handRequest])
        let size = CGSize(width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer))
        for hand in handRequest.results ?? [] {
            sample.personInView = true
            if Self.isPeaceSign(hand, in: size) { sample.peaceSign = true }
        }
    }

    private static func isPeaceSign(_ hand: VNHumanHandPoseObservation, in size: CGSize) -> Bool {
        guard let points = try? hand.recognizedPoints(.all) else { return false }
        func point(_ name: VNHumanHandPoseObservation.JointName) -> CGPoint? {
            guard let p = points[name], p.confidence > 0.3 else { return nil }
            // Pixel space, so finger distances aren't skewed by the frame's aspect ratio.
            return CGPoint(x: p.location.x * size.width, y: p.location.y * size.height)
        }
        guard let wrist = point(.wrist) else { return false }
        // A finger is extended when its tip is clearly farther from the wrist than its middle joint.
        func extended(_ tip: VNHumanHandPoseObservation.JointName, _ pip: VNHumanHandPoseObservation.JointName) -> Bool? {
            guard let t = point(tip), let j = point(pip) else { return nil }
            return hypot(t.x - wrist.x, t.y - wrist.y) > hypot(j.x - wrist.x, j.y - wrist.y) * 1.15
        }
        guard extended(.indexTip, .indexPIP) == true, extended(.middleTip, .middlePIP) == true else { return false }
        // Curled fingers are often low-confidence, so "unknown" counts as folded.
        return extended(.ringTip, .ringPIP) != true && extended(.littleTip, .littlePIP) != true
    }

    // MARK: Flex & hold

    private func analyzeBody(_ buffer: CVPixelBuffer, at time: CFAbsoluteTime, into sample: inout DetectionSample) {
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up)
        try? handler.perform([bodyRequest])
        let size = CGSize(width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer))

        let bodies = (bodyRequest.results ?? []).map { body -> PoseClassifier.Joints in
            let points = (try? body.recognizedPoints(.all)) ?? [:]
            return points.compactMapValues { p in
                p.confidence > 0.3 ? CGPoint(x: p.location.x * size.width, y: p.location.y * size.height) : nil
            }
        }
        guard let joints = bodies.max(by: { $0.count < $1.count }), joints.count >= 5 else {
            previousBody = nil
            return
        }
        sample.personInView = true
        sample.feetInView = joints[.leftAnkle] != nil || joints[.rightAnkle] != nil
        sample.pose = PoseClassifier.classify(joints)

        let xs = joints.values.map(\.x), ys = joints.values.map(\.y)
        let bodySize = max(hypot(xs.max()! - xs.min()!, ys.max()! - ys.min()!), 1)

        if let previous = previousBody, time - previous.time < 0.6 {
            let shared = joints.keys.filter { previous.joints[$0] != nil }
            if shared.count >= 5 {
                let total = shared.reduce(0.0) { sum, name in
                    let a = joints[name]!, b = previous.joints[name]!
                    return sum + hypot(a.x - b.x, a.y - b.y)
                }
                sample.motion = total / Double(shared.count) / bodySize / max(time - previous.time, 0.01)
            }
        }
        previousBody = (joints, time)
    }
}
