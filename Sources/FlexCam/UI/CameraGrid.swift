import AVFoundation
import SwiftUI

struct CameraGrid: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var engine: TriggerEngine

    var body: some View {
        let detectionID = engine.mode.isAutomatic ? cameras.detectionFeed?.id : nil
        TileGrid(items: cameras.activeFeeds) { feed in
            CameraTile(
                feed: feed,
                isDetectionSource: feed.id == detectionID,
                watching: engine.isWatching,
                mirrored: cameras.mirrorPreview,
                skeleton: feed.id == detectionID && engine.showSkeleton ? engine.skeleton : nil,
                ghost: feed.id == detectionID ? ghost : nil
            )
        }
    }

    private var ghost: GhostOverlay? {
        guard engine.mode == .coach, engine.isWatching, engine.showGhost, let target = engine.coachTarget else { return nil }
        return GhostOverlay(skeleton: engine.skeleton, pose: target,
                            figureMirrored: engine.coachReport?.mirrored ?? false,
                            previewMirrored: cameras.mirrorPreview)
    }
}

/// Lays out equally sized 16:9 tiles as large as the space allows.
struct TileGrid<Item: Identifiable, Tile: View>: View {
    let items: [Item]
    @ViewBuilder let tile: (Item) -> Tile
    private let spacing: CGFloat = 12

    var body: some View {
        GeometryReader { geo in
            let fit = GridFit(count: items.count, in: geo.size, spacing: spacing)
            let columns = Array(repeating: GridItem(.fixed(fit.tile.width), spacing: spacing), count: fit.columns)
            LazyVGrid(columns: columns, spacing: spacing) {
                ForEach(items) { item in
                    tile(item).frame(width: fit.tile.width, height: fit.tile.height)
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
    let skeleton: LiveSkeleton?
    let ghost: GhostOverlay?

    var body: some View {
        CameraTileFrame(
            name: feed.name,
            symbol: feed.kind.symbol,
            isDetectionSource: isDetectionSource,
            lit: isDetectionSource && watching
        ) {
            CameraPreview(feed: feed, mirrored: mirrored)
            if let ghost { ghost }
            if let skeleton {
                SkeletonOverlay(skeleton: skeleton, mirrored: mirrored)
            }
            if let failure = feed.failure {
                Label(failure, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding()
            } else if !feed.isRunning {
                ProgressView().controlSize(.small)
            }
        }
        .contextMenu {
            Button(s.useForDetection) { cameras.useForDetection(feed) }
            Button(s.turnOff) { cameras.setEnabled(false, for: feed) }
        }
    }
}

/// The tile chrome: name chip, detection badge, rounded frame. The picture comes from `content`.
struct CameraTileFrame<Content: View>: View {
    let name: String
    let symbol: String
    let isDetectionSource: Bool
    let lit: Bool
    @ViewBuilder let content: Content
    @Environment(\.strings) private var s

    var body: some View {
        ZStack {
            Theme.tile
            content
        }
        .overlay(alignment: .bottomLeading) {
            Label(name, systemImage: symbol)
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
    }
}

struct CameraPreview: NSViewRepresentable {
    let feed: CameraFeed
    let mirrored: Bool

    func makeNSView(context: Context) -> PreviewView {
        PreviewView()
    }

    func updateNSView(_ view: PreviewView, context: Context) {
        view.host(feed.previewLayer)
        feed.setPreviewMirrored(mirrored)
    }
}

/// Hosts a feed's preview layer. The layer belongs to the feed, so a re-created view just takes it over.
final class PreviewView: NSView {
    private weak var hosted: CALayer?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }

    func host(_ previewLayer: CALayer) {
        guard hosted !== previewLayer || previewLayer.superlayer !== layer else { return }
        previewLayer.removeFromSuperlayer()
        layer?.addSublayer(previewLayer)
        hosted = previewLayer
        needsLayout = true
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        hosted?.frame = bounds
        CATransaction.commit()
    }
}
