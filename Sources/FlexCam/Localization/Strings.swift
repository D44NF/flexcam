import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system, english, german

    var id: String { rawValue }

    static let defaultsKey = "appLanguage"

    static var stored: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "") ?? .system
    }

    /// The concrete language; `system` follows the Mac's language list, ignoring FlexCam's own override.
    var resolved: AppLanguage {
        guard self == .system else { return self }
        let global = UserDefaults(suiteName: UserDefaults.globalDomain)?.stringArray(forKey: "AppleLanguages")
        let preferred = global?.first ?? Locale.preferredLanguages.first ?? "en"
        return preferred.hasPrefix("de") ? .german : .english
    }

    var strings: Strings { resolved == .german ? .german : .english }
}

/// Every piece of UI text, once per language. Adding a field forces every language to fill it in.
struct Strings: Sendable {
    // Window and stage
    let camerasLive: @Sendable (Int) -> String
    let errorTitle: String
    let ok: String
    let lookingForCameras: String
    let noCameraOn: String
    let connectCameraHint: String
    let turnOnCameraHint: String
    let permissionTitle: String
    let permissionBody: String
    let openCameraSettings: String
    let stop: String
    let detection: String
    let useForDetection: String
    let turnOff: String

    // Control bar
    let shotsLandHere: String
    let openPhotoFolder: String
    let spaceKey: String
    let modeMenu: String
    let modeTitle: @Sendable (TriggerMode) -> String
    let modeSummary: @Sendable (TriggerMode) -> String
    let shutter: @Sendable (ShutterAction) -> String
    let status: @Sendable (StatusMessage) -> String

    // Sidebar
    let cameras: String
    let iPhoneHint: String
    let cameraKind: @Sendable (CameraKind) -> String
    let cameraOff: String
    let cameraUnavailable: String
    let cameraStarting: String
    let detectionHelp: String
    let output: String
    let change: String
    let open: String
    let useFolder: String
    let sounds: String
    let mirrorPreview: String

    // Mode settings
    let countdown: String
    let noCountdown: String
    let routine: String
    let routineTitle: @Sendable (RoutinePreset) -> String
    let timePerPose: String
    let callOutPoses: String
    let holdFor: String
    let onlyRecognizedPoses: String
    let showSkeleton: String
    let recognitionNote: String

    // Moments
    let photo: String
    let cameraCount: @Sendable (Int) -> String
    let moveToTrash: String
    let showInFinder: String
    let done: String
    let doubleClickToOpen: String

    // Errors
    let noPhotoDelivered: String
    let cameraBusy: String
    let cameraStopped: String

    // Voice
    let voiceLanguage: String
    let callout: @Sendable (BodybuildingPose) -> String
    let routineDone: String

    // Settings
    let general: String
    let language: String
    let languageName: @Sendable (AppLanguage) -> String
    let languageNote: String
}

extension Strings {
    static let english = Strings(
        camerasLive: { $0 == 1 ? "1 camera live" : "\($0) cameras live" },
        errorTitle: "Something went wrong",
        ok: "OK",
        lookingForCameras: "Looking for cameras",
        noCameraOn: "No camera is on",
        connectCameraHint: "Connect a webcam or bring your iPhone close to the Mac.",
        turnOnCameraHint: "Turn on a camera in the sidebar.",
        permissionTitle: "FlexCam needs camera access",
        permissionBody: "Allow FlexCam under Privacy & Security › Camera, then reopen the app.",
        openCameraSettings: "Open Camera Settings",
        stop: "Stop",
        detection: "Detection",
        useForDetection: "Use for Detection",
        turnOff: "Turn Off",

        shotsLandHere: "Your shots land here",
        openPhotoFolder: "Open the photo folder",
        spaceKey: "Space",
        modeMenu: "Mode",
        modeTitle: { mode in
            switch mode {
            case .instant: "Instant"
            case .timer: "Timer"
            case .routine: "Routine"
            case .handSign: "Hand sign"
            case .flexHold: "Flex & hold"
            }
        },
        modeSummary: { mode in
            switch mode {
            case .instant: "Every active camera fires the moment you press the shutter."
            case .timer: "A countdown gives you time to walk back and hit your pose."
            case .routine: "Calls out each pose like a judge, counts down, and shoots every camera. Photos are named after the pose."
            case .handSign: "Show a peace sign or raise a hand above your head to start the countdown, so you never have to walk back to the Mac."
            case .flexHold: "Hit a pose and hold it still. FlexCam shoots, then waits until you move into the next pose."
            }
        },
        shutter: { action in
            switch action {
            case .cancel: "Cancel"
            case .takePhoto: "Take photo"
            case .startTimer: "Start timer"
            case .startRoutine: "Start routine"
            case .startWatching: "Start watching"
            case .stopWatching: "Stop watching"
            }
        },
        status: { message in
            switch message {
            case let .routineProgress(pose, total): "Pose \(pose) of \(total)"
            case .pressToStart: "Press the shutter or Space to start watching"
            case .lowerHand: "Lower your hand for the next shot"
            case let .showPeaceSign(countdown):
                countdown > 0
                    ? "Show a peace sign or raise a hand to start a \(countdown)-second countdown"
                    : "Show a peace sign or raise a hand to take a photo"
            case .moveToNextPose: "Got it. Move into your next pose"
            case .stepIntoFrame: "Step into the frame"
            case let .holdPose(pose): "\(pose.title). Hold it"
            case .stepBack: "Step back so your whole body is in frame"
            case let .hitPose(onlyRecognized):
                onlyRecognized ? "Hit a mandatory pose and hold it" : "Hit a pose and hold it"
            }
        },

        cameras: "Cameras",
        iPhoneHint: "Your iPhone shows up here when it's near this Mac, signed in to the same Apple Account, with Wi-Fi and Bluetooth on.",
        cameraKind: { kind in
            switch kind {
            case .builtIn: "Built-in"
            case .external: "External"
            case .iPhone: "iPhone"
            }
        },
        cameraOff: "Off",
        cameraUnavailable: "Unavailable",
        cameraStarting: "Starting",
        detectionHelp: "Use this camera for pose and hand-sign detection",
        output: "Output",
        change: "Change…",
        open: "Open",
        useFolder: "Use Folder",
        sounds: "Shutter and countdown sounds",
        mirrorPreview: "Mirror preview",

        countdown: "Countdown",
        noCountdown: "None",
        routine: "Routine",
        routineTitle: { preset in
            switch preset {
            case .bodybuilding: "Bodybuilding mandatories"
            case .classicPhysique: "Classic Physique"
            case .checkIn: "Progress check-in"
            }
        },
        timePerPose: "Time per pose",
        callOutPoses: "Call out poses",
        holdFor: "Hold for",
        onlyRecognizedPoses: "Only recognized poses",
        showSkeleton: "Show tracked skeleton",
        recognitionNote: "Recognizes double biceps, lat spreads, side chest, abs and thighs, most muscular and relaxed poses, front and back. Photos of a recognized pose are named after it.",

        photo: "Photo",
        cameraCount: { $0 == 1 ? "1 camera" : "\($0) cameras" },
        moveToTrash: "Move to Trash",
        showInFinder: "Show in Finder",
        done: "Done",
        doubleClickToOpen: "Double-click to open",

        noPhotoDelivered: "No camera delivered a photo.",
        cameraBusy: "This camera is busy or not supported.",
        cameraStopped: "The camera stopped.",

        voiceLanguage: "en-US",
        callout: { pose in
            switch pose {
            case .sideRelaxed: "Quarter turn. \(pose.title)"
            case .backRelaxed, .backDoubleBiceps, .backLatSpread: "Turn around. \(pose.title)"
            default: pose.title
            }
        },
        routineDone: "Routine done. Great work",

        general: "General",
        language: "Language",
        languageName: { language in
            switch language {
            case .system: "System"
            case .english: "English"
            case .german: "Deutsch"
            }
        },
        languageNote: "Menus that come from macOS switch the next time FlexCam starts."
    )

    static let german = Strings(
        camerasLive: { $0 == 1 ? "1 Kamera aktiv" : "\($0) Kameras aktiv" },
        errorTitle: "Etwas ist schiefgelaufen",
        ok: "OK",
        lookingForCameras: "Suche nach Kameras",
        noCameraOn: "Keine Kamera ist an",
        connectCameraHint: "Schließ eine Webcam an oder bring dein iPhone in die Nähe des Mac.",
        turnOnCameraHint: "Schalte in der Seitenleiste eine Kamera ein.",
        permissionTitle: "FlexCam braucht Zugriff auf die Kamera",
        permissionBody: "Erlaube FlexCam unter Datenschutz & Sicherheit › Kamera und öffne die App dann neu.",
        openCameraSettings: "Kamera-Einstellungen öffnen",
        stop: "Stopp",
        detection: "Erkennung",
        useForDetection: "Für Erkennung verwenden",
        turnOff: "Ausschalten",

        shotsLandHere: "Hier landen deine Fotos",
        openPhotoFolder: "Fotoordner öffnen",
        spaceKey: "Leertaste",
        modeMenu: "Modus",
        modeTitle: { mode in
            switch mode {
            case .instant: "Sofort"
            case .timer: "Timer"
            case .routine: "Routine"
            case .handSign: "Handzeichen"
            case .flexHold: "Flexen & halten"
            }
        },
        modeSummary: { mode in
            switch mode {
            case .instant: "Alle aktiven Kameras lösen aus, sobald du den Auslöser drückst."
            case .timer: "Ein Countdown gibt dir Zeit, zurückzugehen und deine Pose einzunehmen."
            case .routine: "Sagt jede Pose wie ein Kampfrichter an, zählt runter und löst alle Kameras aus. Die Fotos werden nach der Pose benannt."
            case .handSign: "Zeig ein Peace-Zeichen oder heb eine Hand über den Kopf, um den Countdown zu starten. So musst du nie zum Mac zurück."
            case .flexHold: "Geh in eine Pose und halte sie still. FlexCam löst aus und wartet, bis du in die nächste Pose wechselst."
            }
        },
        shutter: { action in
            switch action {
            case .cancel: "Abbrechen"
            case .takePhoto: "Foto aufnehmen"
            case .startTimer: "Timer starten"
            case .startRoutine: "Routine starten"
            case .startWatching: "Erkennung starten"
            case .stopWatching: "Erkennung stoppen"
            }
        },
        status: { message in
            switch message {
            case let .routineProgress(pose, total): "Pose \(pose) von \(total)"
            case .pressToStart: "Drück den Auslöser oder die Leertaste, um die Erkennung zu starten"
            case .lowerHand: "Nimm die Hand runter für das nächste Foto"
            case let .showPeaceSign(countdown):
                countdown > 0
                    ? "Zeig ein Peace-Zeichen oder heb eine Hand für einen \(countdown)-Sekunden-Countdown"
                    : "Zeig ein Peace-Zeichen oder heb eine Hand, um ein Foto aufzunehmen"
            case .moveToNextPose: "Hab's. Geh in deine nächste Pose"
            case .stepIntoFrame: "Stell dich ins Bild"
            case let .holdPose(pose): "\(pose.title). Halten"
            case .stepBack: "Geh einen Schritt zurück, damit du ganz im Bild bist"
            case let .hitPose(onlyRecognized):
                onlyRecognized ? "Geh in eine Pflichtpose und halte sie" : "Geh in eine Pose und halte sie"
            }
        },

        cameras: "Kameras",
        iPhoneHint: "Dein iPhone erscheint hier, wenn es in der Nähe dieses Mac ist, mit demselben Apple Account angemeldet ist und WLAN und Bluetooth an sind.",
        cameraKind: { kind in
            switch kind {
            case .builtIn: "Eingebaut"
            case .external: "Extern"
            case .iPhone: "iPhone"
            }
        },
        cameraOff: "Aus",
        cameraUnavailable: "Nicht verfügbar",
        cameraStarting: "Startet",
        detectionHelp: "Diese Kamera für die Posen- und Handzeichen-Erkennung verwenden",
        output: "Speicherort",
        change: "Ändern…",
        open: "Öffnen",
        useFolder: "Ordner verwenden",
        sounds: "Auslöser- und Countdown-Töne",
        mirrorPreview: "Vorschau spiegeln",

        countdown: "Countdown",
        noCountdown: "Keiner",
        routine: "Routine",
        routineTitle: { preset in
            switch preset {
            case .bodybuilding: "Bodybuilding-Pflichtposen"
            case .classicPhysique: "Classic Physique"
            case .checkIn: "Fortschritts-Check-in"
            }
        },
        timePerPose: "Zeit pro Pose",
        callOutPoses: "Posen ansagen",
        holdFor: "Halten für",
        onlyRecognizedPoses: "Nur erkannte Posen",
        showSkeleton: "Erkanntes Skelett zeigen",
        recognitionNote: "Erkennt Double Biceps, Lat Spreads, Side Chest, Abs and Thighs, Most Muscular und lockere Posen, von vorn und von hinten. Fotos einer erkannten Pose werden nach ihr benannt.",

        photo: "Foto",
        cameraCount: { $0 == 1 ? "1 Kamera" : "\($0) Kameras" },
        moveToTrash: "In den Papierkorb legen",
        showInFinder: "Im Finder zeigen",
        done: "Fertig",
        doubleClickToOpen: "Zum Öffnen doppelklicken",

        noPhotoDelivered: "Keine Kamera hat ein Foto geliefert.",
        cameraBusy: "Diese Kamera ist belegt oder wird nicht unterstützt.",
        cameraStopped: "Die Kamera wurde gestoppt.",

        voiceLanguage: "de-DE",
        callout: { pose in
            switch pose {
            case .sideRelaxed: "Vierteldrehung. \(pose.title)"
            case .backRelaxed, .backDoubleBiceps, .backLatSpread: "Umdrehen. \(pose.title)"
            default: pose.title
            }
        },
        routineDone: "Routine fertig. Starke Leistung",

        general: "Allgemein",
        language: "Sprache",
        languageName: { language in
            switch language {
            case .system: "System"
            case .english: "English"
            case .german: "Deutsch"
            }
        },
        languageNote: "Menüs, die von macOS kommen, wechseln beim nächsten Start von FlexCam."
    )

    /// For code outside the view tree (errors, speech). Views use the `strings` environment value.
    static var current: Strings { AppLanguage.stored.strings }
}

private struct StringsKey: EnvironmentKey {
    static let defaultValue = Strings.english
}

extension EnvironmentValues {
    var strings: Strings {
        get { self[StringsKey.self] }
        set { self[StringsKey.self] = newValue }
    }
}
