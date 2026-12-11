import SwiftUI

@main
struct FlexCamApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var cameras: CameraManager
    @StateObject private var library: PhotoLibrary
    @StateObject private var engine: TriggerEngine
    @StateObject private var language = LanguageSettings()

    init() {
        let cameras = CameraManager()
        let library = PhotoLibrary()
        _cameras = StateObject(wrappedValue: cameras)
        _library = StateObject(wrappedValue: library)
        _engine = StateObject(wrappedValue: TriggerEngine(cameras: cameras, library: library))
    }

    var body: some Scene {
        Window("FlexCam", id: "main") {
            ContentView()
                .environmentObject(cameras)
                .environmentObject(library)
                .environmentObject(engine)
                .environment(\.strings, language.strings)
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
                .task { await cameras.start() }
        }
        .defaultSize(width: 1280, height: 820)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu(language.strings.modeMenu) {
                ForEach(Array(TriggerMode.allCases.enumerated()), id: \.element) { index, mode in
                    Button(language.strings.modeTitle(mode)) { engine.mode = mode }
                        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                }
            }
        }

        Window(language.strings.poseLibrary, id: "poses") {
            PoseLibraryView()
                .environment(\.strings, language.strings)
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
                .frame(minWidth: 820, minHeight: 560)
        }
        .defaultSize(width: 960, height: 700)
        .keyboardShortcut("p", modifiers: [.command, .shift])

        Settings {
            SettingsView()
                .environmentObject(language)
                .environment(\.strings, language.strings)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
