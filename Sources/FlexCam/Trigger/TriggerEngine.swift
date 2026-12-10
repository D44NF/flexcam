import AVFoundation
import AppKit

enum TriggerMode: String, CaseIterable, Identifiable {
    case instant, timer, routine, handSign, flexHold

    var id: String { rawValue }

    var title: String {
        switch self {
        case .instant: "Instant"
        case .timer: "Timer"
        case .routine: "Routine"
        case .handSign: "Hand sign"
        case .flexHold: "Flex & hold"
        }
    }

    var symbol: String {
        switch self {
        case .instant: "camera.aperture"
        case .timer: "timer"
        case .routine: "list.number"
        case .handSign: "hand.raised"
        case .flexHold: "figure.arms.open"
        }
    }

    var summary: String {
        switch self {
        case .instant: "Every active camera fires the moment you press the shutter."
        case .timer: "A countdown gives you time to walk back and hit your pose."
        case .routine: "Calls out each pose like a judge, counts down, and shoots every camera. Photos are named after the pose."
        case .handSign: "Show a peace sign to the detection camera to start the countdown, so you never have to walk back to the Mac."
        case .flexHold: "Hit a pose and hold it still. FlexCam shoots, then waits until you move into the next pose."
        }
    }

    var detection: DetectionKind? {
        switch self {
        case .handSign: .hands
        case .flexHold: .body
        default: nil
        }
    }

    var isAutomatic: Bool { detection != nil }
}

/// Decides when to take a photo: right away, after a countdown, through a called-out
/// posing routine, or when the detection camera sees a hand sign or a held pose.
@MainActor
final class TriggerEngine: ObservableObject {
    struct Progress: Equatable {
        var taken: Int
        let total: Int
    }

    @Published var mode: TriggerMode {
        didSet {
            guard mode != oldValue else { return }
            defaults.set(mode.rawValue, forKey: "mode")
            cancelAll()
        }
    }
    @Published var timerSeconds: Int { didSet { defaults.set(timerSeconds, forKey: "timerSeconds") } }
    @Published var routinePreset: RoutinePreset { didSet { defaults.set(routinePreset.rawValue, forKey: "routinePreset") } }
    @Published var routineSeconds: Int { didSet { defaults.set(routineSeconds, forKey: "routineSeconds") } }
    @Published var signCountdown: Int { didSet { defaults.set(signCountdown, forKey: "signCountdown") } }
    @Published var holdSeconds: Double { didSet { defaults.set(holdSeconds, forKey: "holdSeconds") } }
    @Published var onlyRecognizedPoses: Bool { didSet { defaults.set(onlyRecognizedPoses, forKey: "onlyRecognizedPoses") } }
    @Published var voiceOn: Bool { didSet { defaults.set(voiceOn, forKey: "voiceOn") } }
    @Published var soundsOn: Bool { didSet { defaults.set(soundsOn, forKey: "soundsOn") } }

    @Published private(set) var countdown: Int?
    @Published private(set) var routineProgress: Progress?
    /// The pose the routine is currently calling for.
    @Published private(set) var cue: BodybuildingPose?
    @Published private(set) var isBusy = false
    @Published private(set) var isCapturing = false
    @Published private(set) var isWatching = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var personInView = false
    @Published private(set) var feetInView = false
    @Published private(set) var recognizedPose: BodybuildingPose?
    @Published private(set) var awaitingReset = false
    @Published private(set) var flashCount = 0

    let cameras: CameraManager
    let library: PhotoLibrary

    private let analyzer = FrameAnalyzer()
    private let speech = AVSpeechSynthesizer()
    private let defaults = UserDefaults.standard
    private var runTask: Task<Void, Never>?
    private var runID = UUID()
    private var lastCapture = Date.distantPast
    private var streak = 0
    private var releaseStreak = 0
    private var stillSince: Date?
    private var smoothedMotion: Double?
    private var poseCandidate: BodybuildingPose?
    private var poseCandidateCount = 0

    private enum Tuning {
        static let cooldown: TimeInterval = 1.5
        static let confirmSamples = 4  // ~0.4 s of a steady hand sign
        static let releaseSamples = 3
        static let stillMotion = 0.15  // body sizes per second; leaves room for flexing tremor
        static let movedMotion = 0.45
        static let tickFrom = 3
    }

    init(cameras: CameraManager, library: PhotoLibrary) {
        self.cameras = cameras
        self.library = library
        mode = TriggerMode(rawValue: defaults.string(forKey: "mode") ?? "") ?? .routine
        timerSeconds = defaults.object(forKey: "timerSeconds") as? Int ?? 5
        routinePreset = RoutinePreset(rawValue: defaults.string(forKey: "routinePreset") ?? "") ?? .bodybuilding
        routineSeconds = defaults.object(forKey: "routineSeconds") as? Int ?? 5
        signCountdown = defaults.object(forKey: "signCountdown") as? Int ?? 3
        holdSeconds = defaults.object(forKey: "holdSeconds") as? Double ?? 1.0
        onlyRecognizedPoses = defaults.object(forKey: "onlyRecognizedPoses") as? Bool ?? false
        voiceOn = defaults.object(forKey: "voiceOn") as? Bool ?? true
        soundsOn = defaults.object(forKey: "soundsOn") as? Bool ?? true

        analyzer.onSample = { [weak self] sample in self?.handle(sample) }
        cameras.detectionHandler = { [analyzer] buffer in analyzer.process(buffer) }
    }

    var canShoot: Bool { !cameras.activeFeeds.isEmpty }

    var shutterCaption: String {
        if isBusy { return "Cancel" }
        switch mode {
        case .instant: return "Take photo"
        case .timer: return "Start timer"
        case .routine: return "Start routine"
        case .handSign, .flexHold: return isWatching ? "Stop watching" : "Start watching"
        }
    }

    var statusLine: String? {
        if let routineProgress {
            return "Pose \(min(routineProgress.taken + 1, routineProgress.total)) of \(routineProgress.total)"
        }
        guard mode.isAutomatic, !isBusy else { return nil }
        guard isWatching else { return "Press the shutter or Space to start watching" }
        switch mode {
        case .handSign:
            if awaitingReset { return "Lower your hand for the next shot" }
            return signCountdown > 0
                ? "Show a peace sign to start a \(signCountdown)-second countdown"
                : "Show a peace sign to take a photo"
        case .flexHold:
            if awaitingReset { return "Got it. Move into your next pose" }
            if !personInView { return "Step into the frame" }
            if let recognizedPose { return "\(recognizedPose.title). Hold it" }
            if !feetInView { return "Step back so your whole body is in frame" }
            return onlyRecognizedPoses ? "Hit a mandatory pose and hold it" : "Hit a pose and hold it"
        default:
            return nil
        }
    }

    // MARK: Controls

    func shutter() {
        guard canShoot else { return }
        if isBusy {
            cancelRun()
            return
        }
        switch mode {
        case .instant:
            Task { await capture(label: nil) }
        case .timer:
            run { [self] in
                if await runCountdown(timerSeconds) { await capture(label: nil) }
            }
        case .routine:
            run { [self] in await runRoutine() }
        case .handSign, .flexHold:
            isWatching ? stopWatching() : startWatching()
        }
    }

    func cancelAll() {
        cancelRun()
        stopWatching()
    }

    private func cancelRun() {
        runTask?.cancel()
        runTask = nil
        runID = UUID()
        finishRun()
        speech.stopSpeaking(at: .immediate)
    }

    private func finishRun() {
        isBusy = false
        countdown = nil
        routineProgress = nil
        cue = nil
    }

    private func startWatching() {
        resetDetection()
        awaitingReset = false
        isWatching = true
        analyzer.kind = mode.detection
    }

    private func stopWatching() {
        analyzer.kind = nil
        isWatching = false
        awaitingReset = false
        resetDetection()
    }

    private func resetDetection() {
        streak = 0
        releaseStreak = 0
        stillSince = nil
        smoothedMotion = nil
        poseCandidate = nil
        poseCandidateCount = 0
        recognizedPose = nil
        progress = 0
        personInView = false
        feetInView = false
    }

    // MARK: Running

    private func run(_ work: @escaping @MainActor () async -> Void) {
        let id = UUID()
        runID = id
        isBusy = true
        runTask = Task {
            await work()
            guard runID == id else { return }
            runTask = nil
            finishRun()
        }
    }

    /// Returns false when cancelled.
    private func runCountdown(_ seconds: Int) async -> Bool {
        for value in stride(from: seconds, to: 0, by: -1) {
            countdown = value
            if soundsOn && value <= Tuning.tickFrom { SoundEffects.tick() }
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return false }
        }
        countdown = nil
        return true
    }

    private func runRoutine() async {
        let poses = routinePreset.poses
        routineProgress = Progress(taken: 0, total: poses.count)
        for (index, pose) in poses.enumerated() {
            cue = pose
            speak(pose.callout)
            guard await runCountdown(routineSeconds) else { return }
            await capture(label: pose.title)
            routineProgress?.taken = index + 1
            // A beat to relax before the next call-out.
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
        }
        speak("Routine done. Great work")
    }

    private func capture(label: String?) async {
        guard !isCapturing else { return }
        isCapturing = true
        defer { isCapturing = false }
        if soundsOn { SoundEffects.shutter() }
        flashCount += 1
        let captures = await cameras.captureAll()
        lastCapture = Date()
        if captures.isEmpty {
            library.lastError = "No camera delivered a photo."
        } else {
            library.store(captures, label: label)
        }
    }

    private func speak(_ text: String) {
        guard voiceOn else { return }
        speech.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        speech.speak(utterance)
    }

    // MARK: Detection

    private func handle(_ sample: DetectionSample) {
        guard isWatching, !isBusy, !isCapturing else { return }
        personInView = sample.personInView
        let cooledDown = Date().timeIntervalSince(lastCapture) > Tuning.cooldown

        switch mode {
        case .handSign:
            confirmSign(sample.peaceSign, cooledDown: cooledDown)
        case .flexHold:
            feetInView = sample.feetInView
            updateRecognizedPose(sample.pose)
            handleHold(motion: sample.motion, cooledDown: cooledDown)
        default:
            break
        }
    }

    /// Fires once the sign has held for a few samples, then waits until the hand drops before arming again.
    private func confirmSign(_ signal: Bool, cooledDown: Bool) {
        if awaitingReset {
            releaseStreak = signal ? 0 : releaseStreak + 1
            if releaseStreak >= Tuning.releaseSamples { awaitingReset = false }
            progress = 0
            return
        }
        streak = signal ? streak + 1 : 0
        progress = min(1, Double(streak) / Double(Tuning.confirmSamples))
        guard streak >= Tuning.confirmSamples, cooledDown else { return }
        streak = 0
        releaseStreak = 0
        awaitingReset = true
        progress = 0
        run { [self] in
            if await runCountdown(signCountdown) { await capture(label: nil) }
        }
    }

    /// Classification flickers frame to frame, so a pose only counts after two matching samples.
    private func updateRecognizedPose(_ pose: BodybuildingPose?) {
        if pose == poseCandidate {
            poseCandidateCount += 1
        } else {
            poseCandidate = pose
            poseCandidateCount = 1
        }
        if poseCandidateCount >= 2 { recognizedPose = poseCandidate }
    }

    private func handleHold(motion: Double?, cooledDown: Bool) {
        guard let motion else {
            stillSince = nil
            smoothedMotion = nil
            progress = 0
            return
        }
        let smoothed = smoothedMotion.map { $0 * 0.5 + motion * 0.5 } ?? motion
        smoothedMotion = smoothed

        if awaitingReset {
            if smoothed > Tuning.movedMotion { awaitingReset = false }
            progress = 0
            return
        }
        guard smoothed < Tuning.stillMotion, !onlyRecognizedPoses || recognizedPose != nil else {
            stillSince = nil
            progress = 0
            return
        }
        let since = stillSince ?? Date()
        stillSince = since
        let held = Date().timeIntervalSince(since)
        progress = min(1, held / holdSeconds)
        guard held >= holdSeconds, cooledDown else { return }
        stillSince = nil
        awaitingReset = true
        progress = 0
        let label = recognizedPose?.title
        run { [self] in await capture(label: label) }
    }
}

enum SoundEffects {
    private static let shutterSound = NSSound(
        contentsOfFile: "/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/system/Shutter.aif",
        byReference: true
    ) ?? NSSound(named: "Pop")
    private static let tickSound = NSSound(named: "Tink")

    static func shutter() { play(shutterSound) }
    static func tick() { play(tickSound) }

    private static func play(_ sound: NSSound?) {
        sound?.stop()
        sound?.play()
    }
}
