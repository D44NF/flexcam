import AVFoundation
import AppKit

enum TriggerMode: String, CaseIterable, Identifiable {
    case instant, timer, routine, handSign, flexHold, coach

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .instant: "camera.aperture"
        case .timer: "timer"
        case .routine: "list.number"
        case .handSign: "hand.raised"
        case .flexHold: "figure.arms.open"
        case .coach: "brain.head.profile"
        }
    }

    var detection: DetectionKind? {
        switch self {
        case .handSign: .hands
        case .flexHold, .coach: .body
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
    @Published var customRoutine: [BodybuildingPose] { didSet { defaults.set(customRoutine.map(\.rawValue), forKey: "customRoutine") } }
    @Published var routineSeconds: Int { didSet { defaults.set(routineSeconds, forKey: "routineSeconds") } }
    @Published var signCountdown: Int { didSet { defaults.set(signCountdown, forKey: "signCountdown") } }
    @Published var holdSeconds: Double { didSet { defaults.set(holdSeconds, forKey: "holdSeconds") } }
    @Published var onlyRecognizedPoses: Bool { didSet { defaults.set(onlyRecognizedPoses, forKey: "onlyRecognizedPoses") } }
    @Published var voiceOn: Bool { didSet { defaults.set(voiceOn, forKey: "voiceOn") } }
    @Published var showSkeleton: Bool {
        didSet {
            defaults.set(showSkeleton, forKey: "showSkeleton")
            if !showSkeleton { skeleton.clear() }
        }
    }
    @Published var soundsOn: Bool { didSet { defaults.set(soundsOn, forKey: "soundsOn") } }
    @Published var coachThreshold: Int { didSet { defaults.set(coachThreshold, forKey: "coachThreshold") } }
    @Published var coachPoses: [BodybuildingPose] {
        didSet {
            defaults.set(coachPoses.map(\.rawValue), forKey: "coachPoses")
            if coachIndex >= coachPoses.count { coachIndex = 0 }
        }
    }
    @Published var showGhost: Bool { didSet { defaults.set(showGhost, forKey: "showGhost") } }
    /// Which of `coachPoses` the coach is teaching right now.
    @Published private(set) var coachIndex = 0

    @Published private(set) var countdown: Int?
    @Published private(set) var routineProgress: Progress?
    /// The pose the routine is currently calling for.
    @Published private(set) var cue: BodybuildingPose?
    @Published private(set) var isBusy = false
    @Published private(set) var isCapturing = false
    @Published private(set) var isWatching = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var personInView = false
    @Published private(set) var upperBodyInFrame = false
    @Published private(set) var recognizedPose: BodybuildingPose?
    @Published private(set) var awaitingReset = false
    @Published private(set) var flashCount = 0
    /// The coach's live judgment of the current pose.
    @Published private(set) var coachReport: FormReport?
    /// Feedback on the last photo the coach took.
    @Published private(set) var coachFeedback: CoachFeedback?

    let cameras: CameraManager
    let library: PhotoLibrary
    let skeleton = LiveSkeleton()

    private let analyzer = FrameAnalyzer()
    private let speech = AVSpeechSynthesizer()
    private let defaults = UserDefaults.standard
    private var runTask: Task<Void, Never>?
    private var runID = UUID()
    private var lastCapture = Date.distantPast
    private var streak = 0
    private var releaseStreak = 0
    private var stillSince: Date?
    private var poseVote = PoseVote()
    private var lastSpokenLine: String?
    private var lastCueSpeech = Date.distantPast

    private enum Tuning {
        static let cooldown: TimeInterval = 1.5
        static let confirmSamples = 4  // ~0.4 s of a steady hand sign
        static let releaseSamples = 3
        // Torso lengths per second over a half-second window. Flexing tremor stays well below
        // `stillMotion`; moving an arm into a new pose easily passes `movedMotion`.
        static let stillMotion = 0.15
        static let movedMotion = 0.6
        static let tickFrom = 3
        // Spoken corrections: a new cue after a short pause, the same cue again only after a while.
        static let cueGap: TimeInterval = 2.5
        static let cueRepeat: TimeInterval = 7
    }

    init(cameras: CameraManager, library: PhotoLibrary) {
        self.cameras = cameras
        self.library = library
        mode = TriggerMode(rawValue: defaults.string(forKey: "mode") ?? "") ?? .routine
        timerSeconds = defaults.object(forKey: "timerSeconds") as? Int ?? 5
        routinePreset = RoutinePreset(rawValue: defaults.string(forKey: "routinePreset") ?? "") ?? .bodybuilding
        customRoutine = Self.storedPoses(defaults, key: "customRoutine") ?? RoutinePreset.bodybuilding.poses
        routineSeconds = defaults.object(forKey: "routineSeconds") as? Int ?? 5
        signCountdown = defaults.object(forKey: "signCountdown") as? Int ?? 3
        holdSeconds = defaults.object(forKey: "holdSeconds") as? Double ?? 1.0
        onlyRecognizedPoses = defaults.object(forKey: "onlyRecognizedPoses") as? Bool ?? false
        voiceOn = defaults.object(forKey: "voiceOn") as? Bool ?? true
        showSkeleton = defaults.object(forKey: "showSkeleton") as? Bool ?? true
        soundsOn = defaults.object(forKey: "soundsOn") as? Bool ?? true
        coachThreshold = defaults.object(forKey: "coachThreshold") as? Int ?? 85
        // Front-facing poses work seated at a desk, where most people use the coach.
        coachPoses = Self.storedPoses(defaults, key: "coachPoses")
            ?? [.frontDoubleBiceps, .frontLatSpread, .sideChest, .absAndThighs, .mostMuscular]
        showGhost = defaults.object(forKey: "showGhost") as? Bool ?? true

        analyzer.onSample = { [weak self] sample in self?.handle(sample) }
        cameras.detectionHandler = { [analyzer] buffer in analyzer.process(buffer) }
    }

    var canShoot: Bool { !cameras.activeFeeds.isEmpty }

    var coachTarget: BodybuildingPose? {
        coachPoses.indices.contains(coachIndex) ? coachPoses[coachIndex] : nil
    }

    /// Moves the coach on to the next pose without a photo.
    func skipCoachPose() {
        advanceCoach(after: nil)
    }

    var routinePoses: [BodybuildingPose] {
        routinePreset == .custom ? customRoutine : routinePreset.poses
    }

    /// Switches to the custom routine, starting from the current preset's poses.
    func customizeRoutine() {
        guard routinePreset != .custom else { return }
        customRoutine = routinePreset.poses
        routinePreset = .custom
    }

    private static func storedPoses(_ defaults: UserDefaults, key: String) -> [BodybuildingPose]? {
        defaults.stringArray(forKey: key)?.compactMap(BodybuildingPose.init(rawValue:))
    }

    var shutterAction: ShutterAction {
        if isBusy { return .cancel }
        switch mode {
        case .instant: return .takePhoto
        case .timer: return .startTimer
        case .routine: return .startRoutine
        case .handSign, .flexHold, .coach: return isWatching ? .stopWatching : .startWatching
        }
    }

    var status: StatusMessage? {
        if let routineProgress {
            return .routineProgress(pose: min(routineProgress.taken + 1, routineProgress.total), of: routineProgress.total)
        }
        guard mode.isAutomatic, !isBusy else { return nil }
        guard isWatching else { return .pressToStart }
        switch mode {
        case .handSign:
            return awaitingReset ? .lowerHand : .showPeaceSign(countdown: signCountdown)
        case .flexHold:
            if awaitingReset { return .moveToNextPose }
            if !personInView { return .stepIntoFrame }
            if let recognizedPose { return .holdPose(recognizedPose) }
            if !upperBodyInFrame { return .stepBack }
            return .hitPose(onlyRecognized: onlyRecognizedPoses)
        case .coach:
            if awaitingReset { return .moveToNextPose }
            guard personInView, let coachReport else { return .stepIntoFrame }
            if coachReport.score >= coachThreshold { return .coachReady(coachReport.pose) }
            return coachReport.cues.first.map { .coachCue($0) } ?? .coachCue(.hitPose)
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
        case .handSign, .flexHold, .coach:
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
        if mode == .coach {
            coachIndex = 0
            coachFeedback = nil
            if let coachTarget { speak(Strings.current.callout(coachTarget)) }
        }
    }

    /// Goes to the next pose, or ends the lesson after the last one. `score` is said first when a photo was taken.
    private func advanceCoach(after score: Int?) {
        coachIndex += 1
        resetDetection()
        // After a photo, wait for a move first: the next pose can have the same arms (abs and thighs, then vacuum).
        awaitingReset = score != nil
        let s = Strings.current
        let next = coachTarget.map(s.callout) ?? s.coachLessonDone
        speak(score.map { "\(s.coachScore($0)). \(next)" } ?? next)
        if coachTarget == nil {
            stopWatching()
            coachIndex = 0
        }
    }

    private func stopWatching() {
        analyzer.kind = nil
        skeleton.clear()
        isWatching = false
        awaitingReset = false
        resetDetection()
    }

    private func resetDetection() {
        streak = 0
        releaseStreak = 0
        stillSince = nil
        poseVote.reset()
        recognizedPose = nil
        coachReport = nil
        lastSpokenLine = nil
        progress = 0
        personInView = false
        upperBodyInFrame = false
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
        let poses = routinePoses
        guard !poses.isEmpty else { return }
        routineProgress = Progress(taken: 0, total: poses.count)
        for (index, pose) in poses.enumerated() {
            cue = pose
            speak(Strings.current.callout(pose))
            guard await runCountdown(routineSeconds) else { return }
            await capture(label: pose.title)
            routineProgress?.taken = index + 1
            // A beat to relax before the next call-out.
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
        }
        speak(Strings.current.routineDone)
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
            library.lastError = Strings.current.noPhotoDelivered
        } else {
            library.store(captures, label: label)
        }
    }

    private func speak(_ text: String) {
        guard voiceOn else { return }
        speech.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: Strings.current.voiceLanguage)
        speech.speak(utterance)
    }

    // MARK: Detection

    private func handle(_ sample: DetectionSample) {
        guard isWatching else { return }
        // Keeps tracking during countdowns, so it's clear what the camera sees. The coach's ghost
        // follows it too, so it updates even with the skeleton hidden.
        skeleton.update(joints: sample.joints, frameSize: sample.frameSize)
        guard !isBusy, !isCapturing else { return }
        personInView = sample.personInView
        let cooledDown = Date().timeIntervalSince(lastCapture) > Tuning.cooldown

        switch mode {
        case .handSign:
            confirmSign(sample.peaceSign || sample.handRaised, cooledDown: cooledDown)
        case .flexHold:
            upperBodyInFrame = sample.upperBodyInFrame
            recognizedPose = poseVote.add(sample.pose)
            let label = recognizedPose?.title
            handleHold(motion: sample.motion, ready: !onlyRecognizedPoses || recognizedPose != nil, cooledDown: cooledDown) { [self] in
                await capture(label: label)
            }
        case .coach:
            upperBodyInFrame = sample.upperBodyInFrame
            guard let target = coachTarget else { break }
            let report = sample.personInView
                ? FormCoach.assess(sample.joints, frameSize: sample.frameSize, target: target)
                : nil
            coachReport = report
            let ready = report.map { $0.score >= coachThreshold } ?? false
            if !awaitingReset, let status { speakCoaching(Strings.current.status(status)) }
            handleHold(motion: sample.motion, ready: ready, cooledDown: cooledDown) { [self] in
                await capture(label: target.title)
                guard let report else { return }
                advanceCoach(after: report.score)
                // The model can take a few seconds; don't hold up the next pose for it.
                Task { coachFeedback = await ShotFeedback.write(pose: target, report: report, strings: Strings.current) }
            }
        default:
            break
        }
    }

    /// Says the current correction, without talking over itself or nagging with the same line.
    private func speakCoaching(_ line: String) {
        let since = Date().timeIntervalSince(lastCueSpeech)
        let due = line == lastSpokenLine ? since > Tuning.cueRepeat : since > Tuning.cueGap
        // Never cut off a call-out or a score.
        guard voiceOn, due, !speech.isSpeaking else { return }
        lastSpokenLine = line
        lastCueSpeech = Date()
        speak(line)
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

    /// Shoots once the athlete is `ready` and has held still for `holdSeconds`, then waits for a new pose.
    private func handleHold(motion: Double?, ready: Bool, cooledDown: Bool, shoot: @escaping @MainActor () async -> Void) {
        guard let motion else {
            stillSince = nil
            progress = 0
            return
        }
        if awaitingReset {
            if motion > Tuning.movedMotion { awaitingReset = false }
            progress = 0
            return
        }
        guard motion < Tuning.stillMotion, ready else {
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
        run(shoot)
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
