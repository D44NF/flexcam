import AVFoundation
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var library: PhotoLibrary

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
            .navigationSubtitle(subtitle)
        }
        .frame(minWidth: 1000, minHeight: 640)
        .alert("Something went wrong", isPresented: errorShown) {
            Button("OK") {}
        } message: {
            Text(library.lastError ?? "")
        }
    }

    private var subtitle: String {
        let live = cameras.activeFeeds.count
        return live == 1 ? "1 camera live" : "\(live) cameras live"
    }

    private var errorShown: Binding<Bool> {
        Binding(get: { library.lastError != nil }, set: { if !$0 { library.lastError = nil } })
    }
}

struct StageView: View {
    @EnvironmentObject private var cameras: CameraManager
    @EnvironmentObject private var engine: TriggerEngine
    @State private var flashOpacity = 0.0

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if cameras.activeFeeds.isEmpty {
                    EmptyStage()
                } else {
                    CameraGrid()
                }
                Color.white.opacity(flashOpacity).allowsHitTesting(false)
                CountdownOverlay()
            }
            .overlay(alignment: .top) {
                if let line = engine.statusLine {
                    StatusPill(text: line, live: engine.isWatching || engine.isBusy)
                        .padding(.top, 18)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: engine.statusLine)

            ControlBar()
        }
        .background(Theme.stage)
        .onChange(of: engine.flashCount) { flash() }
        .background {
            Button("Stop") { engine.cancelAll() }
                .keyboardShortcut(.cancelAction)
                .frame(width: 0, height: 0)
                .opacity(0)
        }
    }

    private func flash() {
        withAnimation(.linear(duration: 0.05)) {
            flashOpacity = 0.75
        } completion: {
            withAnimation(.easeOut(duration: 0.45)) { flashOpacity = 0 }
        }
    }
}

struct CountdownOverlay: View {
    @EnvironmentObject private var engine: TriggerEngine

    var body: some View {
        VStack(spacing: 0) {
            if let cue = engine.cue {
                Text(cue.title.uppercased())
                    .font(Theme.display(54))
                    .foregroundStyle(Theme.gold)
                    .multilineTextAlignment(.center)
                    .id(cue)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
            if let value = engine.countdown {
                Text("\(value)")
                    .font(Theme.display(220))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(countsDown: true))
            }
        }
        .shadow(color: .black.opacity(0.6), radius: 24)
        .animation(.snappy(duration: 0.3), value: engine.countdown)
        .animation(.snappy(duration: 0.3), value: engine.cue)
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

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "web.camera")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(cameras.feeds.isEmpty ? "Looking for cameras" : "No camera is on")
                .font(.title3.weight(.semibold))
            Text(cameras.feeds.isEmpty
                 ? "Connect a webcam or bring your iPhone close to the Mac."
                 : "Turn on a camera in the sidebar.")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PermissionView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "video.slash")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("FlexCam needs camera access")
                .font(.title2.weight(.semibold))
            Text("Allow FlexCam under Privacy & Security › Camera, then reopen the app.")
                .foregroundStyle(.secondary)
            Button("Open Camera Settings") {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!)
            }
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.stage)
    }
}
