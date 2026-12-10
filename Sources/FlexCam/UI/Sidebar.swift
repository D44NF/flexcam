import SwiftUI

struct Sidebar: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var engine: TriggerEngine
    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.strings) private var s

    var body: some View {
        List {
            Section(s.cameras) {
                if cameras.feeds.isEmpty {
                    Text(s.lookingForCameras)
                        .foregroundStyle(.secondary)
                }
                ForEach(cameras.feeds) { feed in
                    CameraRow(feed: feed)
                }
                if !cameras.feeds.contains(where: { $0.kind == .iPhone }) {
                    Label {
                        Text(s.iPhoneHint)
                    } icon: {
                        Image(systemName: "iphone")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Section(s.modeTitle(engine.mode)) {
                Text(s.modeSummary(engine.mode))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ModeSettings()
            }

            Section(s.output) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(library.folder.lastPathComponent)
                    Text((library.folder.deletingLastPathComponent().path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                HStack {
                    Button(s.change) { library.chooseFolder() }
                    Button(s.open) { library.openFolder() }
                }
                Toggle(s.sounds, isOn: $engine.soundsOn)
                Toggle(s.mirrorPreview, isOn: $cameras.mirrorPreview)
            }
        }
        .listStyle(.sidebar)
    }
}

struct CameraRow: View {
    @ObservedObject var feed: CameraFeed
    @EnvironmentObject private var cameras: CameraManager
    @Environment(\.strings) private var s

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
            .help(s.detectionHelp)
            Toggle("", isOn: Binding(get: { enabled }, set: { cameras.setEnabled($0, for: feed) }))
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
    }

    private func subtitle(enabled: Bool, isDetection: Bool) -> String {
        guard enabled else { return s.cameraOff }
        if feed.failure != nil { return s.cameraUnavailable }
        if !feed.isRunning { return s.cameraStarting }
        let kind = s.cameraKind(feed.kind)
        return isDetection ? "\(kind) · \(s.detection)" : kind
    }
}

struct ModeSettings: View {
    @EnvironmentObject private var engine: TriggerEngine
    @Environment(\.strings) private var s

    var body: some View {
        switch engine.mode {
        case .instant:
            EmptyView()
        case .timer:
            Picker(s.countdown, selection: $engine.timerSeconds) {
                ForEach([3, 5, 10, 15], id: \.self) { Text("\($0) s").tag($0) }
            }
        case .routine:
            Picker(s.routine, selection: $engine.routinePreset) {
                ForEach(RoutinePreset.allCases) { Text(s.routineTitle($0)).tag($0) }
            }
            Picker(s.timePerPose, selection: $engine.routineSeconds) {
                ForEach([3, 5, 8, 10], id: \.self) { Text("\($0) s").tag($0) }
            }
            Toggle(s.callOutPoses, isOn: $engine.voiceOn)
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
            Picker(s.countdown, selection: $engine.signCountdown) {
                ForEach([0, 3, 5, 10], id: \.self) { Text($0 == 0 ? s.noCountdown : "\($0) s").tag($0) }
            }
        case .flexHold:
            Picker(s.holdFor, selection: $engine.holdSeconds) {
                ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { Text("\($0.formatted()) s").tag($0) }
            }
            Toggle(s.onlyRecognizedPoses, isOn: $engine.onlyRecognizedPoses)
            Text(s.recognitionNote)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
