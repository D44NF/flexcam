import AVFoundation
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.strings) private var s
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        NavigationSplitView {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 250, ideal: 280, max: 340)
        } detail: {
            Group {
                if cameras.authorization == .denied || cameras.authorization == .restricted {
                    PermissionView()
                } else {
                    StageView()
                }
            }
            .navigationTitle("FlexCam")
            .navigationSubtitle(s.camerasLive(cameras.activeFeeds.count))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { openWindow(id: "poses") } label: {
                        Label(s.poseLibrary, systemImage: "figure.strengthtraining.traditional")
                    }
                    .help(s.poseLibrary)
                }
            }
        }
        .frame(minWidth: 1000, minHeight: 640)
        .alert(s.errorTitle, isPresented: errorShown) {
            Button(s.ok) {}
        } message: {
            Text(library.lastError ?? "")
        }
    }

    private var errorShown: Binding<Bool> {
        Binding(get: { library.lastError != nil }, set: { if !$0 { library.lastError = nil } })
    }
}

struct StageView: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var engine: TriggerEngine
    @Environment(\.strings) private var s
    @State private var flashOpacity = 0.0

    var body: some View {
        StageLayout(
            status: engine.status,
            live: engine.isWatching || engine.isBusy,
            cue: engine.cue,
            countdown: engine.countdown,
            flashOpacity: flashOpacity
        ) {
            ZStack(alignment: .bottomTrailing) {
                if cameras.activeFeeds.isEmpty {
                    EmptyStage()
                } else {
                    CameraGrid()
                }
                if let coachPanel {
                    coachPanel
                        .padding(28)
                        .transition(.opacity)
                }
                if let shownPose {
                    PoseCard(pose: shownPose)
                        .padding(28)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.2), value: shownPose)
        } controls: {
            ControlBar()
        }
        .onChange(of: engine.flashCount) { flash() }
        .background {
            Button(s.stop) { engine.cancelAll() }
                .keyboardShortcut(.cancelAction)
                .frame(width: 0, height: 0)
                .opacity(0)
        }
    }

    /// The called-out or recognized pose, so the athlete sees which muscles to flex.
    private var shownPose: BodybuildingPose? {
        switch engine.mode {
        case .routine: engine.cue
        case .flexHold: engine.isWatching ? engine.recognizedPose : nil
        default: nil
        }
    }

    /// Stays up after the last pose, so the feedback on the final photo can still be read.
    private var coachPanel: CoachPanel? {
        guard engine.mode == .coach, engine.isWatching || engine.coachFeedback != nil else { return nil }
        let watching = engine.isWatching
        let step: (Int, Int)? = watching ? (engine.coachIndex + 1, engine.coachPoses.count) : nil
        let onSkip: (() -> Void)? = watching ? { [engine] in engine.skipCoachPose() } : nil
        return CoachPanel(
            target: watching ? engine.coachTarget : nil,
            step: step,
            report: engine.coachReport,
            feedback: engine.coachFeedback,
            threshold: engine.coachThreshold,
            onSkip: onSkip
        )
    }

    private func flash() {
        withAnimation(.linear(duration: 0.05)) {
            flashOpacity = 0.75
        } completion: {
            withAnimation(.easeOut(duration: 0.45)) { flashOpacity = 0 }
        }
    }
}

/// The stage arrangement: camera area with flash, countdown and status on top, controls below.
struct StageLayout<Cameras: View, Controls: View>: View {
    let status: StatusMessage?
    let live: Bool
    let cue: BodybuildingPose?
    let countdown: Int?
    let flashOpacity: Double
    @ViewBuilder let cameras: Cameras
    @ViewBuilder let controls: Controls
    @Environment(\.strings) private var s

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                cameras
                Color.white.opacity(flashOpacity).allowsHitTesting(false)
                CountdownOverlay(cue: cue, countdown: countdown)
            }
            .overlay(alignment: .top) {
                if let status {
                    StatusPill(text: s.status(status), live: live)
                        .padding(.top, 18)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: status)

            controls
        }
        .background(Theme.stage)
    }
}

struct CountdownOverlay: View {
    let cue: BodybuildingPose?
    let countdown: Int?

    var body: some View {
        VStack(spacing: 0) {
            if let cue {
                Text(cue.title.uppercased())
                    .font(Theme.display(54))
                    .foregroundStyle(Theme.gold)
                    .multilineTextAlignment(.center)
                    .id(cue)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
            if let countdown {
                Text("\(countdown)")
                    .font(Theme.display(220))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(countsDown: true))
            }
        }
        .shadow(color: .black.opacity(0.6), radius: 24)
        .animation(.snappy(duration: 0.3), value: countdown)
        .animation(.snappy(duration: 0.3), value: cue)
        .padding(40)
        .allowsHitTesting(false)
    }
}

struct StatusPill: View {
    let text: String
    let live: Bool

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(live ? Theme.gold : Color.white.opacity(0.4))
                .frame(width: 7, height: 7)
            Text(text)
                .font(.system(size: 13, weight: .medium))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.hairline))
    }
}

struct EmptyStage: View {
    @EnvironmentObject private var cameras: CameraManager
    @Environment(\.strings) private var s

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "web.camera")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(cameras.feeds.isEmpty ? s.lookingForCameras : s.noCameraOn)
                .font(.title3.weight(.semibold))
            Text(cameras.feeds.isEmpty ? s.connectCameraHint : s.turnOnCameraHint)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PermissionView: View {
    @Environment(\.strings) private var s

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "video.slash")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(s.permissionTitle)
                .font(.title2.weight(.semibold))
            Text(s.permissionBody)
                .foregroundStyle(.secondary)
            Button(s.openCameraSettings) {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!)
            }
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.stage)
    }
}
