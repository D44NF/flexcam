import SwiftUI

struct Sidebar: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var engine: TriggerEngine
    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.strings) private var s

    var body: some View {
        SidebarLayout(
            searching: cameras.feeds.isEmpty,
            showsIPhoneHint: !cameras.feeds.contains(where: { $0.kind == .iPhone }),
            mode: engine.mode,
            folder: library.folder,
            soundsOn: $engine.soundsOn,
            mirrorPreview: $cameras.mirrorPreview,
            onChangeFolder: library.chooseFolder,
            onOpenFolder: library.openFolder
        ) {
            ForEach(cameras.feeds) { feed in
                CameraRow(feed: feed)
            }
        } modeSettings: {
            ModeSettings()
        }
    }
}

struct SidebarLayout<CameraRows: View, ModeSettingsContent: View>: View {
    let searching: Bool
    let showsIPhoneHint: Bool
    let mode: TriggerMode
    let folder: URL
    @Binding var soundsOn: Bool
    @Binding var mirrorPreview: Bool
    let onChangeFolder: () -> Void
    let onOpenFolder: () -> Void
    @ViewBuilder let cameraRows: CameraRows
    @ViewBuilder let modeSettings: ModeSettingsContent
    @Environment(\.strings) private var s

    var body: some View {
        List {
            Section(s.cameras) {
                if searching {
                    Text(s.lookingForCameras)
                        .foregroundStyle(.secondary)
                }
                cameraRows
                if showsIPhoneHint {
                    Label {
                        Text(s.iPhoneHint).lineLimit(nil)
                    } icon: {
                        Image(systemName: "iphone")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Section(s.modeTitle(mode)) {
                // Sidebar rows default to one line; these descriptions need to wrap.
                Text(s.modeSummary(mode))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                modeSettings
            }

            Section(s.output) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(folder.lastPathComponent)
                    Text((folder.deletingLastPathComponent().path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                HStack {
                    Button(s.change, action: onChangeFolder)
                    Button(s.open, action: onOpenFolder)
                }
                Toggle(s.sounds, isOn: $soundsOn)
                Toggle(s.mirrorPreview, isOn: $mirrorPreview)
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
        CameraRowContent(
            name: feed.name,
            symbol: feed.kind.symbol,
            subtitle: subtitle(enabled: enabled, isDetection: isDetection),
            enabled: Binding(get: { enabled }, set: { cameras.setEnabled($0, for: feed) }),
            isDetection: isDetection,
            onUseForDetection: { cameras.useForDetection(feed) }
        )
    }

    private func subtitle(enabled: Bool, isDetection: Bool) -> String {
        guard enabled else { return s.cameraOff }
        if feed.failure != nil { return s.cameraUnavailable }
        if !feed.isRunning { return s.cameraStarting }
        let kind = s.cameraKind(feed.kind)
        return isDetection ? "\(kind) · \(s.detection)" : kind
    }
}

struct CameraRowContent: View {
    let name: String
    let symbol: String
    let subtitle: String
    @Binding var enabled: Bool
    let isDetection: Bool
    let onUseForDetection: () -> Void
    @Environment(\.strings) private var s

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .frame(width: 20)
                .foregroundStyle(enabled ? Theme.gold : Color.secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button(action: onUseForDetection) {
                Image(systemName: isDetection ? "viewfinder.circle.fill" : "viewfinder.circle")
            }
            .buttonStyle(.borderless)
            .foregroundStyle(isDetection ? Theme.gold : Color.secondary)
            .disabled(!enabled)
            .help(s.detectionHelp)
            Toggle("", isOn: $enabled)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
    }
}

/// A pose in the sidebar's list; clicking it shows the pose's mannequin.
private struct PoseListRow: View {
    let number: Int
    let pose: BodybuildingPose
    let isCurrent: Bool
    @State private var showsFigure = false
    @Environment(\.strings) private var s

    var body: some View {
        Button { showsFigure.toggle() } label: {
            HStack(spacing: 8) {
                Text("\(number)")
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
                    .frame(width: 16, alignment: .trailing)
                Text(pose.title)
                    .foregroundStyle(isCurrent ? Theme.gold : Color.primary)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(s.showFigure)
        .popover(isPresented: $showsFigure, arrowEdge: .trailing) {
            PoseCard(pose: pose)
                .padding(6)
        }
    }
}

struct ModeSettings: View {
    @EnvironmentObject private var engine: TriggerEngine
    @Environment(\.strings) private var s
    @State private var choosing: PoseList?

    private enum PoseList: Identifiable {
        case routine, coach
        var id: Self { self }
    }

    var body: some View {
        settings
            .sheet(item: $choosing) { list in
                PoseLibraryView(selection: list == .routine ? $engine.customRoutine : $engine.coachPoses) { choosing = nil }
                    .frame(width: 920, height: 640)
            }
    }

    /// The poses in order, the current one in gold.
    private func poseList(_ poses: [BodybuildingPose], current: BodybuildingPose?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(Array(poses.enumerated()), id: \.offset) { index, pose in
                PoseListRow(number: index + 1, pose: pose, isCurrent: current == pose)
            }
        }
        .font(.callout)
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var settings: some View {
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
            Button(s.choosePoses) {
                engine.customizeRoutine()
                choosing = .routine
            }
            poseList(engine.routinePoses, current: engine.cue)
        case .handSign:
            Picker(s.countdown, selection: $engine.signCountdown) {
                ForEach([0, 3, 5, 10], id: \.self) { Text($0 == 0 ? s.noCountdown : "\($0) s").tag($0) }
            }
            Toggle(s.showSkeleton, isOn: $engine.showSkeleton)
        case .flexHold:
            Picker(s.holdFor, selection: $engine.holdSeconds) {
                ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { Text("\($0.formatted()) s").tag($0) }
            }
            Toggle(s.onlyRecognizedPoses, isOn: $engine.onlyRecognizedPoses)
            Toggle(s.showSkeleton, isOn: $engine.showSkeleton)
            Text(s.recognitionNote)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        case .coach:
            Picker(s.coachThreshold, selection: $engine.coachThreshold) {
                ForEach([75, 85, 95], id: \.self) { Text("\($0)").tag($0) }
            }
            Picker(s.holdFor, selection: $engine.holdSeconds) {
                ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { Text("\($0.formatted()) s").tag($0) }
            }
            Toggle(s.speakCorrections, isOn: $engine.voiceOn)
            Toggle(s.showGhost, isOn: $engine.showGhost)
                .help(s.ghostNote)
            Toggle(s.showSkeleton, isOn: $engine.showSkeleton)
            Text(s.coachPoses)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            poseList(engine.coachPoses, current: engine.isWatching ? engine.coachTarget : nil)
            Button(s.choosePoses) { choosing = .coach }
        }
    }
}
