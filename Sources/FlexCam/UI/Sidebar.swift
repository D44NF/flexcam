import SwiftUI

struct Sidebar: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var engine: TriggerEngine
    @EnvironmentObject private var library: PhotoLibrary

    var body: some View {
        List {
            Section("Cameras") {
                if cameras.feeds.isEmpty {
                    Text("Looking for cameras")
                        .foregroundStyle(.secondary)
                }
                ForEach(cameras.feeds) { feed in
                    CameraRow(feed: feed)
                }
                if !cameras.feeds.contains(where: { $0.kind == .iPhone }) {
                    Label {
                        Text("Your iPhone shows up here when it's near this Mac, signed in to the same Apple Account, with Wi-Fi and Bluetooth on.")
                    } icon: {
                        Image(systemName: "iphone")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Section(engine.mode.title) {
                Text(engine.mode.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ModeSettings()
            }

            Section("Output") {
                VStack(alignment: .leading, spacing: 2) {
                    Text(library.folder.lastPathComponent)
                    Text((library.folder.deletingLastPathComponent().path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                HStack {
                    Button("Change…") { library.chooseFolder() }
                    Button("Open") { library.openFolder() }
                }
                Toggle("Shutter and countdown sounds", isOn: $engine.soundsOn)
                Toggle("Mirror preview", isOn: $cameras.mirrorPreview)
            }
        }
        .listStyle(.sidebar)
    }
}

struct CameraRow: View {
    @ObservedObject var feed: CameraFeed
    @EnvironmentObject private var cameras: CameraManager

    var body: some View {
        let enabled = cameras.isEnabled(feed)
        let isDetection = enabled && cameras.detectionFeed?.id == feed.id
        HStack(spacing: 10) {
            Image(systemName: feed.kind.symbol)
                .frame(width: 20)
                .foregroundStyle(enabled ? Theme.gold : Color.secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(feed.name).lineLimit(1)
                Text(subtitle(enabled: enabled, isDetection: isDetection))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button {
                cameras.useForDetection(feed)
            } label: {
                Image(systemName: isDetection ? "viewfinder.circle.fill" : "viewfinder.circle")
            }
            .buttonStyle(.borderless)
            .foregroundStyle(isDetection ? Theme.gold : Color.secondary)
            .disabled(!enabled)
            .help("Use this camera for pose and hand-sign detection")
            Toggle("", isOn: Binding(get: { enabled }, set: { cameras.setEnabled($0, for: feed) }))
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
    }

    private func subtitle(enabled: Bool, isDetection: Bool) -> String {
        guard enabled else { return "Off" }
        if feed.failure != nil { return "Unavailable" }
        if !feed.isRunning { return "Starting" }
        return isDetection ? "\(feed.kind.label) · Detection" : feed.kind.label
    }
}

struct ModeSettings: View {
    @EnvironmentObject private var engine: TriggerEngine

    var body: some View {
        switch engine.mode {
        case .instant:
            EmptyView()
        case .timer:
            Picker("Countdown", selection: $engine.timerSeconds) {
                ForEach([3, 5, 10, 15], id: \.self) { Text("\($0) s").tag($0) }
            }
        case .routine:
            Picker("Routine", selection: $engine.routinePreset) {
                ForEach(RoutinePreset.allCases) { Text($0.title).tag($0) }
            }
            Picker("Time per pose", selection: $engine.routineSeconds) {
                ForEach([3, 5, 8, 10], id: \.self) { Text("\($0) s").tag($0) }
            }
            Toggle("Call out poses", isOn: $engine.voiceOn)
            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(engine.routinePreset.poses.enumerated()), id: \.offset) { index, pose in
                    HStack(spacing: 8) {
                        Text("\(index + 1)")
                            .monospacedDigit()
                            .foregroundStyle(.tertiary)
                            .frame(width: 16, alignment: .trailing)
                        Text(pose.title)
                            .foregroundStyle(engine.cue == pose ? Theme.gold : Color.primary)
                    }
                }
            }
            .font(.callout)
            .padding(.vertical, 4)
        case .handSign:
            Picker("Countdown", selection: $engine.signCountdown) {
                ForEach([0, 3, 5, 10], id: \.self) { Text($0 == 0 ? "None" : "\($0) s").tag($0) }
            }
        case .flexHold:
            Picker("Hold for", selection: $engine.holdSeconds) {
                ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { Text("\($0.formatted()) s").tag($0) }
            }
            Toggle("Only recognized poses", isOn: $engine.onlyRecognizedPoses)
            Text("Recognizes double biceps, lat spreads, side chest, abs and thighs, most muscular and relaxed poses, front and back. Photos of a recognized pose are named after it.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
