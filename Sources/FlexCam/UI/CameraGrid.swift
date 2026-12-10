import AVFoundation
import SwiftUI

struct CameraGrid: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var engine: TriggerEngine
    private let spacing: CGFloat = 12

    var body: some View {
        let feeds = cameras.activeFeeds
        let detectionID = engine.mode.isAutomatic ? cameras.detectionFeed?.id : nil
        GeometryReader { geo in
            let fit = GridFit(count: feeds.count, in: geo.size, spacing: spacing)
            let columns = Array(repeating: GridItem(.fixed(fit.tile.width), spacing: spacing), count: fit.columns)
            LazyVGrid(columns: columns, spacing: spacing) {
                ForEach(feeds) { feed in
                    CameraTile(
                        feed: feed,
                        isDetectionSource: feed.id == detectionID,
                        watching: engine.isWatching,
                        mirrored: cameras.mirrorPreview
                    )
                    .frame(width: fit.tile.width, height: fit.tile.height)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .padding(16)
    }
}

/// Picks the column count that gives the largest tiles for the available space.
struct GridFit {
    let columns: Int
    let tile: CGSize

    init(count: Int, in size: CGSize, spacing: CGFloat, aspect: CGFloat = 16 / 9) {
        var bestColumns = 1
        var bestWidth: CGFloat = 0
        for columns in 1...max(count, 1) {
            let rows = Int((Double(count) / Double(columns)).rounded(.up))
            let widthLimit = (size.width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
            let heightLimit = (size.height - spacing * CGFloat(max(rows, 1) - 1)) / CGFloat(max(rows, 1))
            let width = max(0, min(widthLimit, heightLimit * aspect))
            if width > bestWidth {
                bestWidth = width
                bestColumns = columns
            }
        }
        columns = bestColumns
        tile = CGSize(width: bestWidth, height: bestWidth / aspect)
    }
}

struct CameraTile: View {
    @ObservedObject var feed: CameraFeed
    @EnvironmentObject private var cameras: CameraManager
    @Environment(\.strings) private var s
    let isDetectionSource: Bool
    let watching: Bool
    let mirrored: Bool

    private var lit: Bool { isDetectionSource && watching }

    var body: some View {
        ZStack {
            Theme.tile
            CameraPreview(session: feed.session, mirrored: mirrored, isRunning: feed.isRunning)
            if let failure = feed.failure {
                Label(failure, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding()
            } else if !feed.isRunning {
                ProgressView().controlSize(.small)
            }
        }
        .overlay(alignment: .bottomLeading) {
            Label(feed.name, systemImage: feed.kind.symbol)
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(10)
        }
        .overlay(alignment: .topTrailing) {
            if isDetectionSource {
                Label(s.detection, systemImage: "viewfinder")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .foregroundStyle(lit ? Color.black : Color.white)
                    .background(Theme.gold.opacity(lit ? 0.95 : 0.25), in: Capsule())
                    .padding(10)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(lit ? Theme.gold : Theme.hairline, lineWidth: lit ? 2 : 1)
        }
        .contextMenu {
            Button(s.useForDetection) { cameras.useForDetection(feed) }
            Button(s.turnOff) { cameras.setEnabled(false, for: feed) }
        }
    }
}

struct CameraPreview: NSViewRepresentable {
    let session: AVCaptureSession
    let mirrored: Bool
    /// The preview connection only exists once the session has its input, so a change here re-applies mirroring.
    let isRunning: Bool

    func makeNSView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        return view
    }

    func updateNSView(_ view: PreviewView, context: Context) {
        guard let connection = view.previewLayer.connection, connection.isVideoMirroringSupported else { return }
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = mirrored
    }
}

final class PreviewView: NSView {
    let previewLayer = AVCaptureVideoPreviewLayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        // Aspect fit shows exactly what lands in the photo, including portrait iPhone framing.
        previewLayer.videoGravity = .resizeAspect
        layer = previewLayer
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }
}
