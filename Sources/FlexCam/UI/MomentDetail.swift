import SwiftUI

struct MomentDetail: View {
    let moment: Moment
    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.dismiss) private var dismiss
    @Environment(\.strings) private var s

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(moment.label ?? s.photo)
                    .font(Theme.display(30))
                Text(moment.date.formatted(date: .abbreviated, time: .standard))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(s.cameraCount(moment.shots.count))
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .top, spacing: 16) {
                if let pose = moment.pose {
                    PoseCard(pose: pose)
                }
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: 12)], spacing: 12) {
                        ForEach(moment.shots) { ShotView(shot: $0) }
                    }
                }
            }
            HStack {
                Button(s.moveToTrash, role: .destructive) {
                    library.trash(moment)
                    dismiss()
                }
                Spacer()
                Button(s.showInFinder) { library.reveal(moment) }
                Button(s.done) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(minWidth: 720, minHeight: 520)
    }
}

private struct ShotView: View {
    let shot: Shot
    @Environment(\.strings) private var s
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
            .help(s.doubleClickToOpen)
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
