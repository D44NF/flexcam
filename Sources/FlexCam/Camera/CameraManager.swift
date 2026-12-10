import AVFoundation
import AppKit

/// Discovers every connected camera (built-in, USB, iPhone via Continuity Camera)
/// and keeps a running feed for each one the user has switched on.
@MainActor
final class CameraManager: ObservableObject {
    @Published private(set) var feeds: [CameraFeed] = []
    @Published private(set) var authorization = AVCaptureDevice.authorizationStatus(for: .video)
    @Published private(set) var detectionCameraID: String?
    @Published private var enabledOverrides: [String: Bool]
    @Published var mirrorPreview: Bool {
        didSet { defaults.set(mirrorPreview, forKey: Keys.mirror) }
    }

    /// Receives frames from the detection camera on its capture queue.
    var detectionHandler: (@Sendable (CVPixelBuffer) -> Void)? {
        didSet { wireDetection() }
    }

    private let discovery = AVCaptureDevice.DiscoverySession(
        deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera],
        mediaType: .video,
        position: .unspecified
    )
    private var devicesObservation: NSKeyValueObservation?
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let enabled = "cameraEnabled"
        static let detection = "detectionCamera"
        static let mirror = "mirrorPreview"
    }

    init() {
        enabledOverrides = defaults.dictionary(forKey: Keys.enabled) as? [String: Bool] ?? [:]
        detectionCameraID = defaults.string(forKey: Keys.detection)
        mirrorPreview = defaults.object(forKey: Keys.mirror) as? Bool ?? true
    }

    var activeFeeds: [CameraFeed] { feeds.filter(isEnabled) }

    var detectionFeed: CameraFeed? {
        activeFeeds.first { $0.id == detectionCameraID } ?? activeFeeds.first
    }

    func start() async {
        if authorization == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .video)
            authorization = AVCaptureDevice.authorizationStatus(for: .video)
        }
        guard authorization == .authorized, devicesObservation == nil else { return }
        devicesObservation = discovery.observe(\.devices, options: [.initial, .new]) { [weak self] _, _ in
            Task { @MainActor in self?.syncDevices() }
        }
    }

    func isEnabled(_ feed: CameraFeed) -> Bool {
        // The iPhone switches into webcam mode as soon as a session opens, so it stays opt-in.
        enabledOverrides[feed.id] ?? (feed.kind != .iPhone)
    }

    func setEnabled(_ enabled: Bool, for feed: CameraFeed) {
        enabledOverrides[feed.id] = enabled
        defaults.set(enabledOverrides, forKey: Keys.enabled)
        applyRunningState()
    }

    func useForDetection(_ feed: CameraFeed) {
        detectionCameraID = feed.id
        defaults.set(feed.id, forKey: Keys.detection)
        wireDetection()
    }

    /// Fires every running camera at the same moment.
    func captureAll() async -> [Capture] {
        let targets = activeFeeds.filter(\.isRunning)
        return await withTaskGroup(of: (Int, Capture?).self) { group in
            for (index, feed) in targets.enumerated() {
                let name = feed.name
                group.addTask {
                    let data = await feed.captureStill()
                    return (index, data.map { Capture(cameraName: name, data: $0) })
                }
            }
            var collected: [(Int, Capture)] = []
            for await (index, capture) in group {
                if let capture { collected.append((index, capture)) }
            }
            return collected.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    private func syncDevices() {
        let devices = discovery.devices
        let ids = Set(devices.map(\.uniqueID))
        for feed in feeds where !ids.contains(feed.id) {
            feed.setFrameHandler(nil)
            feed.stop()
        }
        var next = feeds.filter { ids.contains($0.id) }
        for device in devices where !next.contains(where: { $0.id == device.uniqueID }) {
            next.append(CameraFeed(device: device))
        }
        next.sort { ($0.kind.sortOrder, $0.name) < ($1.kind.sortOrder, $1.name) }
        feeds = next
        applyRunningState()
    }

    private func applyRunningState() {
        for feed in feeds {
            if isEnabled(feed) { feed.start() } else { feed.stop() }
        }
        wireDetection()
    }

    private func wireDetection() {
        let target = detectionFeed?.id
        for feed in feeds {
            feed.setFrameHandler(feed.id == target ? detectionHandler : nil)
        }
    }
}
