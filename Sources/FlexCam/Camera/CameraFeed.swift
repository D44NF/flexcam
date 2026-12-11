import AVFoundation
import CoreImage

enum CameraKind {
    case builtIn, external, iPhone

    init(_ device: AVCaptureDevice) {
        switch device.deviceType {
        case .builtInWideAngleCamera: self = .builtIn
        case .continuityCamera: self = .iPhone
        default: self = .external
        }
    }

    var symbol: String {
        switch self {
        case .builtIn: "laptopcomputer"
        case .external: "web.camera"
        case .iPhone: "iphone"
        }
    }

    var sortOrder: Int {
        switch self {
        case .builtIn: 0
        case .external: 1
        case .iPhone: 2
        }
    }
}

/// One camera with its own capture session. macOS has no multi-cam session,
/// so every device runs an independent session side by side.
final class CameraFeed: NSObject, ObservableObject, Identifiable {
    let device: AVCaptureDevice
    let kind: CameraKind
    let session = AVCaptureSession()

    var id: String { device.uniqueID }
    var name: String { device.localizedName }

    @Published private(set) var isRunning = false
    @Published private(set) var failure: String?

    /// Owned by the feed and connected on the session queue. Attaching a preview to the session
    /// from the main thread raced `startRunning` and crashed AVFoundation.
    let previewLayer: AVCaptureVideoPreviewLayer

    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue: DispatchQueue
    private let frameQueue: DispatchQueue
    private var configured = false
    private var pendingPhotos: [Int64: PhotoCaptureDelegate] = [:]  // sessionQueue only

    private let lock = NSLock()
    private var latestFrame: CVPixelBuffer?
    private var frameHandler: (@Sendable (CVPixelBuffer) -> Void)?
    private var runtimeErrorObserver: NSObjectProtocol?

    private static let ciContext = CIContext()

    init(device: AVCaptureDevice) {
        self.device = device
        self.kind = CameraKind(device)
        sessionQueue = DispatchQueue(label: "flexcam.session.\(device.uniqueID)")
        frameQueue = DispatchQueue(label: "flexcam.frames.\(device.uniqueID)")
        previewLayer = AVCaptureVideoPreviewLayer(sessionWithNoConnection: session)
        // Aspect fit shows exactly what lands in the photo, including portrait iPhone framing.
        previewLayer.videoGravity = .resizeAspect
        super.init()
        runtimeErrorObserver = NotificationCenter.default.addObserver(
            forName: .AVCaptureSessionRuntimeError, object: session, queue: .main
        ) { [weak self] note in
            let error = note.userInfo?[AVCaptureSessionErrorKey] as? Error
            self?.failure = error?.localizedDescription ?? Strings.current.cameraStopped
            self?.isRunning = false
        }
    }

    deinit {
        if let runtimeErrorObserver { NotificationCenter.default.removeObserver(runtimeErrorObserver) }
    }

    func setFrameHandler(_ handler: (@Sendable (CVPixelBuffer) -> Void)?) {
        lock.withLock { frameHandler = handler }
    }

    func start() {
        sessionQueue.async { [self] in
            if !configured {
                do {
                    try configure()
                } catch {
                    let message = error.localizedDescription
                    DispatchQueue.main.async { self.failure = message }
                    return
                }
            }
            if !session.isRunning { session.startRunning() }
            let running = session.isRunning
            DispatchQueue.main.async {
                self.isRunning = running
                if running { self.failure = nil }
            }
        }
    }

    func setPreviewMirrored(_ mirrored: Bool) {
        sessionQueue.async { [self] in
            guard let connection = previewLayer.connection, connection.isVideoMirroringSupported else { return }
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = mirrored
        }
    }

    func stop() {
        sessionQueue.async { [self] in
            if session.isRunning { session.stopRunning() }
            lock.withLock { latestFrame = nil }
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    private func configure() throws {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        let input = try AVCaptureDeviceInput(device: device)
        guard session.canAddInput(input) else { throw FeedError.inputRejected }
        session.addInput(input)

        if let port = input.ports.first(where: { $0.mediaType == .video }) {
            let preview = AVCaptureConnection(inputPort: port, videoPreviewLayer: previewLayer)
            if session.canAddConnection(preview) { session.addConnection(preview) }
        }

        if session.canSetSessionPreset(.photo) {
            session.sessionPreset = .photo
        } else if session.canSetSessionPreset(.high) {
            session.sessionPreset = .high
        }

        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: frameQueue)
        if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
        configured = true
    }

    /// Takes a full-quality still. Falls back to the latest preview frame if the photo pipeline fails.
    func captureStill() async -> Data? {
        let photo: Data? = await withCheckedContinuation { continuation in
            sessionQueue.async { [self] in
                guard session.isRunning, photoOutput.connection(with: .video) != nil else {
                    continuation.resume(returning: nil)
                    return
                }
                let settings = photoOutput.availablePhotoCodecTypes.contains(.jpeg)
                    ? AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
                    : AVCapturePhotoSettings()
                let id = settings.uniqueID
                let delegate = PhotoCaptureDelegate { [weak self] data in
                    self?.sessionQueue.async { self?.pendingPhotos[id] = nil }
                    continuation.resume(returning: data)
                }
                pendingPhotos[id] = delegate
                photoOutput.capturePhoto(with: settings, delegate: delegate)
                // Some webcams never call back; don't let one camera hold up the whole moment.
                sessionQueue.asyncAfter(deadline: .now() + 4) { delegate.finish(nil) }
            }
        }
        return photo ?? latestFrameJPEG()
    }

    private func latestFrameJPEG() -> Data? {
        guard let buffer = lock.withLock({ latestFrame }) else { return nil }
        let options = [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.92]
        return Self.ciContext.jpegRepresentation(
            of: CIImage(cvPixelBuffer: buffer),
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
            options: options
        )
    }
}

// Session state stays on sessionQueue and frame state behind the lock.
extension CameraFeed: @unchecked Sendable {}

extension CameraFeed: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let handler = lock.withLock { () -> (@Sendable (CVPixelBuffer) -> Void)? in
            latestFrame = buffer
            return frameHandler
        }
        handler?(buffer)
    }
}

private enum FeedError: LocalizedError {
    case inputRejected

    var errorDescription: String? { Strings.current.cameraBusy }
}

private final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let lock = NSLock()
    private var completion: ((Data?) -> Void)?

    init(completion: @escaping (Data?) -> Void) {
        self.completion = completion
    }

    /// Delivers the result once; later calls are ignored.
    func finish(_ data: Data?) {
        let pending = lock.withLock { () -> ((Data?) -> Void)? in
            defer { completion = nil }
            return completion
        }
        pending?(data)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        finish(error == nil ? photo.fileDataRepresentation() : nil)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) {
        finish(nil)
    }
}
