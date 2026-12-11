import AppKit
import Metal
import SceneKit
import SwiftUI
import XCTest
@testable import FlexCam

/// Renders the README screenshots from the real views, with placeholder art instead of camera frames
/// and generic camera names. Skipped unless FLEXCAM_SCREENSHOTS_DIR is set
/// (see scripts/render-readme-screenshots.sh).
@MainActor
final class ReadmeScreenshots: XCTestCase {
    private let windowSize = CGSize(width: 1280, height: 780)

    func testRenderScreenshots() throws {
        guard let directory = ProcessInfo.processInfo.environment["FLEXCAM_SCREENSHOTS_DIR"] else {
            throw XCTSkip("Set FLEXCAM_SCREENSHOTS_DIR to render the README screenshots.")
        }
        _ = NSApplication.shared
        let output = URL(fileURLWithPath: directory, isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        for scenario in Scenario.allCases {
            let engine = TriggerEngine(cameras: CameraManager(), library: PhotoLibrary())
            engine.mode = scenario.mode
            try renderWindow(window(scenario, engine: engine), size: windowSize,
                             subtitle: Strings.english.camerasLive(cameras.count),
                             to: output.appendingPathComponent("stage-\(scenario.rawValue).png"))
        }
        let library = PoseLibraryView(
            selection: .constant([.frontDoubleBiceps, .vacuum, .arnoldThreeQuarterBack, .victoryPose, .zanePose]),
            focused: .arnoldThreeQuarterBack,
            figureProgress: 1,
            onDone: {}
        )
        .environment(\.strings, Strings.english)
        .environment(\.colorScheme, .dark)
        .tint(Theme.gold)
        try renderWindow(library, size: CGSize(width: 1100, height: 760), title: Strings.english.poseLibrary,
                         to: output.appendingPathComponent("pose-library.png"))
        try renderPoseGrid(to: output.appendingPathComponent("poses.png"))
    }

    /// Every pose's mannequin. A test of its own, because SceneKit has to render offscreen
    /// instead of through ImageRenderer, which can't draw an SCNView.
    func testRenderMannequins() throws {
        guard let directory = ProcessInfo.processInfo.environment["FLEXCAM_SCREENSHOTS_DIR"] else {
            throw XCTSkip("Set FLEXCAM_SCREENSHOTS_DIR to render the README screenshots.")
        }
        let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
        let snapshots = BodybuildingPose.allCases.map { pose in
            let scene = Mannequin.scene(for: pose)
            renderer.scene = scene
            renderer.pointOfView = scene.rootNode.childNode(withName: "camera", recursively: false)
            return renderer.snapshot(atTime: 0, with: CGSize(width: 240, height: 340), antialiasingMode: .multisampling4X)
        }
        let columns = Array(repeating: GridItem(.fixed(150), spacing: 12), count: 5)
        let grid = LazyVGrid(columns: columns, spacing: 14) {
            ForEach(Array(zip(BodybuildingPose.allCases, snapshots)), id: \.0) { pose, snapshot in
                VStack(spacing: 8) {
                    Image(nsImage: snapshot)
                        .resizable()
                        .frame(width: 120, height: 170)
                    Text(pose.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(height: 32, alignment: .top)
                }
                .padding(.top, 12)
                .frame(width: 150)
                .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(24)
        .background(Theme.stage)
        let image = ImageRenderer(content: grid)
        image.scale = 2
        guard let cgImage = image.cgImage else { return XCTFail("No mannequin grid image") }
        let url = URL(fileURLWithPath: directory, isDirectory: true).appendingPathComponent("mannequins.png")
        try NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])!.write(to: url)
    }

    // MARK: Scenarios

    enum Scenario: String, CaseIterable {
        case routine
        case flexHold = "flex-hold"
        case coach

        var mode: TriggerMode {
            switch self {
            case .routine: .routine
            case .flexHold: .flexHold
            case .coach: .coach
            }
        }
        var status: StatusMessage {
            switch self {
            case .routine: .routineProgress(pose: 1, of: 8)
            case .flexHold: .holdPose(.frontDoubleBiceps)
            case .coach: .coachCue(.raiseElbow(.left))
            }
        }
        var cue: BodybuildingPose? { self == .routine ? .frontDoubleBiceps : nil }
        var countdown: Int? { self == .routine ? 3 : nil }
        var progress: Double { self == .flexHold ? 0.65 : 0 }
        var shutter: ShutterAction { self == .routine ? .cancel : .stopWatching }
    }

    private let coachReport = FormReport(pose: .frontDoubleBiceps, score: 82, cues: [.raiseElbow(.left), .raiseFist(.both)], mirrored: false)
    private let coachFeedback = CoachFeedback(
        pose: .backDoubleBiceps,
        score: 91,
        text: "Wide, even back double biceps with a strong sweep. Next time, squeeze the fists a little higher to peak the biceps.",
        source: .appleIntelligence
    )

    private struct FixtureCamera: Identifiable {
        let id: String
        let name: String
        let symbol: String
        let figure: String
        let portrait: Bool
    }

    private let cameras = [
        FixtureCamera(id: "mac", name: "FaceTime HD Camera", symbol: "laptopcomputer", figure: "figure.arms.open", portrait: false),
        FixtureCamera(id: "phone", name: "iPhone Camera", symbol: "iphone", figure: "figure.arms.open", portrait: true),
        FixtureCamera(id: "usb", name: "USB Webcam", symbol: "web.camera", figure: "figure.stand", portrait: false),
    ]

    // MARK: Views

    private func window(_ scenario: Scenario, engine: TriggerEngine) -> some View {
        let s = Strings.english
        return HStack(spacing: 0) {
            SidebarLayout(
                searching: false,
                showsIPhoneHint: false,
                mode: scenario.mode,
                folder: URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Pictures/FlexCam"),
                soundsOn: .constant(true),
                mirrorPreview: .constant(true),
                onChangeFolder: {},
                onOpenFolder: {}
            ) {
                ForEach(cameras) { camera in
                    let detection = camera.id == "mac"
                    CameraRowContent(
                        name: camera.name,
                        symbol: camera.symbol,
                        subtitle: detection ? "Built-in · Detection" : (camera.id == "phone" ? "iPhone" : "External"),
                        enabled: .constant(true),
                        isDetection: detection,
                        onUseForDetection: {}
                    )
                }
            } modeSettings: {
                ModeSettings()
            }
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.115))
            .frame(width: 290)

            Rectangle().fill(Color.black).frame(width: 1)

            StageLayout(
                status: scenario.status,
                live: true,
                cue: scenario.cue,
                countdown: scenario.countdown,
                flashOpacity: 0
            ) {
                ZStack(alignment: .bottomTrailing) {
                    TileGrid(items: cameras) { camera in
                        CameraTileFrame(
                            name: camera.name,
                            symbol: camera.symbol,
                            isDetectionSource: scenario.mode.isAutomatic && camera.id == "mac",
                            lit: scenario.mode.isAutomatic && camera.id == "mac"
                        ) {
                            PlaceholderFrame(figure: camera.figure, portrait: camera.portrait)
                            if scenario == .coach && camera.id == "mac" {
                                GhostOverlay(skeleton: self.ghostAnchor(), pose: .frontDoubleBiceps,
                                             figureMirrored: false, previewMirrored: true, progress: 1)
                            }
                        }
                    }
                    if scenario == .coach {
                        CoachPanel(target: .frontDoubleBiceps, step: (1, 5), report: coachReport,
                                   feedback: coachFeedback, threshold: 85, onSkip: {})
                            .padding(28)
                    }
                }
            } controls: {
                ControlBarLayout {
                    ModePicker(selection: .constant(scenario.mode))
                } shutter: {
                    ShutterControl(
                        mode: scenario.mode,
                        active: true,
                        progress: scenario.progress,
                        caption: s.shutter(scenario.shutter),
                        enabled: true,
                        action: {}
                    )
                } shots: {
                    FilmstripContent(moments: fixtureMoments(), onSelect: { _ in }, onOpenFolder: {})
                }
            }
        }
        .environmentObject(engine)
        .environment(\.strings, s)
        .environment(\.colorScheme, .dark)
        .frame(width: windowSize.width, height: windowSize.height)
    }

    /// Puts the coach's ghost over the placeholder figure, as if the camera tracked it.
    private func ghostAnchor() -> LiveSkeleton {
        let skeleton = LiveSkeleton()
        let size = CGSize(width: 1600, height: 900)
        skeleton.update(joints: [
            .leftShoulder: CGPoint(x: 870, y: 522), .rightShoulder: CGPoint(x: 730, y: 522),
            .leftHip: CGPoint(x: 840, y: 351), .rightHip: CGPoint(x: 760, y: 351),
        ], frameSize: size)
        return skeleton
    }

    private func fixtureMoments() -> [Moment] {
        let figures = ["figure.arms.open", "figure.stand", "figure.arms.open", "figure.stand"]
        return figures.enumerated().map { index, figure in
            let renderer = ImageRenderer(content: PlaceholderFrame(figure: figure, portrait: false).frame(width: 128, height: 128))
            renderer.scale = 1
            let shot = Shot(cameraName: "FaceTime HD Camera", url: URL(fileURLWithPath: "/dev/null"), thumbnail: renderer.cgImage)
            return Moment(date: Date(), label: nil, shots: Array(repeating: shot, count: index == 0 ? 3 : 1))
        }
    }

    // MARK: Rendering

    /// Every pose figure in one grid, grouped like the pose library.
    private func renderPoseGrid(to url: URL) throws {
        let columns = Array(repeating: GridItem(.fixed(150), spacing: 12), count: 5)
        let grid = LazyVGrid(columns: columns, spacing: 14) {
            ForEach(BodybuildingPose.allCases) { pose in
                VStack(spacing: 8) {
                    PoseFigureView(pose: pose, highlighted: Set(pose.muscles.map(\.part)), progress: 1)
                        .frame(width: 120, height: 170)
                    Text(pose.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(height: 32, alignment: .top)
                }
                .padding(.top, 12)
                .frame(width: 150)
                .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(24)
        .background(Theme.stage)
        let renderer = ImageRenderer(content: grid)
        renderer.scale = 2
        guard let image = renderer.cgImage else { return XCTFail("No pose grid image") }
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: url)
    }

    private func renderWindow(_ content: some View, size: CGSize, title: String = "FlexCam", subtitle: String = "", to url: URL) throws {
        let window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -10_000, y: -10_000), size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        // ARC owns the window; letting AppKit release it on close too would over-release it.
        window.isReleasedWhenClosed = false
        window.title = title
        window.subtitle = subtitle
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = NSHostingView(rootView: content.frame(width: size.width, height: size.height))
        window.orderFrontRegardless()
        defer { window.close() }
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))

        // The theme frame includes the title bar, so the shot looks like a real window.
        guard let frameView = window.contentView?.superview,
              let rep = frameView.bitmapImageRepForCachingDisplay(in: frameView.bounds) else {
            XCTFail("Could not snapshot the window")
            return
        }
        frameView.cacheDisplay(in: frameView.bounds, to: rep)
        guard let image = rep.cgImage else { return XCTFail("No image") }
        try Self.writeFramed(image, width: size.width, to: url)
    }

    /// Rounds the corners like a macOS window and adds a soft shadow on a transparent canvas.
    private static func writeFramed(_ image: CGImage, width: CGFloat, to url: URL) throws {
        let scale = CGFloat(image.width) / width
        let margin = 48 * scale
        let size = CGSize(width: CGFloat(image.width) + margin * 2, height: CGFloat(image.height) + margin * 2)
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let rect = CGRect(x: margin, y: margin, width: CGFloat(image.width), height: CGFloat(image.height))
        let shape = CGPath(roundedRect: rect, cornerWidth: 12 * scale, cornerHeight: 12 * scale, transform: nil)

        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -14 * scale), blur: 40 * scale, color: CGColor(gray: 0, alpha: 0.45))
        context.addPath(shape)
        context.setFillColor(CGColor(gray: 0.1, alpha: 1))
        context.fillPath()
        context.restoreGState()

        context.addPath(shape)
        context.clip()
        context.draw(image, in: rect)

        let output = NSBitmapImageRep(cgImage: context.makeImage()!)
        try output.representation(using: .png, properties: [:])!.write(to: url)
    }
}

/// Stand-in for a camera frame: a stage under a spotlight with a neutral figure.
private struct PlaceholderFrame: View {
    let figure: String
    let portrait: Bool

    var body: some View {
        GeometryReader { geo in
            let frame = portrait
                ? CGSize(width: geo.size.height * 9 / 16, height: geo.size.height)
                : geo.size
            ZStack {
                LinearGradient(colors: [Color(white: 0.16), Color(white: 0.05)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Theme.gold.opacity(0.35), .clear], center: .top, startRadius: 0, endRadius: frame.height * 0.9)
                Ellipse()
                    .fill(Theme.gold.opacity(0.12))
                    .frame(width: frame.width * 0.6, height: frame.height * 0.08)
                    .offset(y: frame.height * 0.36)
                Image(systemName: figure)
                    .resizable()
                    .scaledToFit()
                    .frame(height: frame.height * 0.66)
                    .foregroundStyle(
                        LinearGradient(colors: [Color(white: 0.85), Color(white: 0.45)], startPoint: .top, endPoint: .bottom)
                    )
                    .offset(y: frame.height * 0.05)
            }
            .frame(width: frame.width, height: frame.height)
            .clipped()
            .frame(width: geo.size.width, height: geo.size.height)
            .background(Color.black)
        }
    }
}
