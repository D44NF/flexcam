import SwiftUI

struct MomentDetail: View {
    let moment: Moment
    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(moment.label ?? "Photo")
                    .font(Theme.display(30))
                Text(moment.date.formatted(date: .abbreviated, time: .standard))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(moment.shots.count == 1 ? "1 camera" : "\(moment.shots.count) cameras")
                    .foregroundStyle(.secondary)
            }
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: 12)], spacing: 12) {
                    ForEach(moment.shots) { ShotView(shot: $0) }
                }
            }
            HStack {
                Button("Move to Trash", role: .destructive) {
                    library.trash(moment)
                    dismiss()
                }
                Spacer()
                Button("Show in Finder") { library.reveal(moment) }
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(minWidth: 720, minHeight: 520)
    }
}

private struct ShotView: View {
    let shot: Shot
    @State private var image: CGImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                Theme.tile
                if let image = image ?? shot.thumbnail {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFit()
                }
            }
            .frame(height: 340)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .onTapGesture(count: 2) { NSWorkspace.shared.open(shot.url) }
            .help("Double-click to open")
            Text(shot.cameraName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .task {
            let url = shot.url
            image = await Task.detached { PhotoLibrary.thumbnail(of: url, maxPixel: 1600) }.value
        }
    }
}
