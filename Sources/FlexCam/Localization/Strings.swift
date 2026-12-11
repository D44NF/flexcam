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

    // Pose library
    let poseLibrary: String
    let poseGroup: @Sendable (PoseGroup) -> String
    let muscle: @Sendable (Muscle) -> String
    let poseGuide: @Sendable (BodybuildingPose) -> PoseGuide
    let musclesHeading: String
    let dragToTurn: String
    let showFigure: String
    let howToHeading: String
    let tipHeading: String
    let yourSelection: @Sendable (Int) -> String
    let addPose: String
    let removePose: String
    let choosePoses: String
    let pickAPose: String
    let dragToReorder: String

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

    // AI coach
    let cue: @Sendable (FormCue) -> String
    let coachScore: @Sendable (Int) -> String
    let coachPoses: String
    let showGhost: String
    let ghostNote: String
    let skipPose: String
    let coachLessonDone: String
    let coachLastShot: String
    let coachSourceAI: String
    let coachSourceRules: String
    let coachThreshold: String
    let speakCorrections: String
    let coachInstructions: String
    let coachPrompt: @Sendable (BodybuildingPose, Int, [FormCue]) -> String
    let coachFallback: @Sendable (Int, FormCue?) -> String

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
            case .coach: "AI coach"
            }
        },
        modeSummary: { mode in
            switch mode {
            case .instant: "Every active camera fires the moment you press the shutter."
            case .timer: "A countdown gives you time to walk back and hit your pose."
            case .routine: "Calls out each pose like a judge, counts down, and shoots every camera. Photos are named after the pose."
            case .handSign: "Show a peace sign or raise a hand above your head to start the countdown, so you never have to walk back to the Mac."
            case .flexHold: "Hit a pose and hold it still. FlexCam shoots, then waits until you move into the next pose."
            case .coach: "Teaches the poses you pick, one after another. A faded figure shows each pose over your camera, the coach scores how closely you match it and tells you what to fix, and shoots when the score is high and you hold still. Feedback on every photo comes from Apple Intelligence on your Mac where available."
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
            case .stepIntoFrame: "Get into the frame"
            case let .holdPose(pose): "\(pose.title). Hold it"
            case .stepBack: "Move back so your head and arms are in frame"
            case let .hitPose(onlyRecognized):
                onlyRecognized ? "Hit a mandatory pose and hold it" : "Hit a pose and hold it"
            case let .coachCue(cue): englishCue(cue)
            case let .coachReady(pose): "\(pose.title). Perfect, hold it"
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
            case .custom: "Your own poses"
            }
        },
        timePerPose: "Time per pose",
        callOutPoses: "Call out poses",
        holdFor: "Hold for",
        onlyRecognizedPoses: "Only recognized poses",
        showSkeleton: "Show tracked skeleton",
        recognitionNote: "Recognizes double biceps, lat spreads, side chest, abs and thighs, most muscular and relaxed poses, front and back. Photos of a recognized pose are named after it.",

        poseLibrary: "Pose Library",
        poseGroup: { englishGroup($0) },
        muscle: { englishMuscle($0) },
        poseGuide: { englishGuide($0) },
        musclesHeading: "Muscles",
        dragToTurn: "Drag to turn the figure",
        showFigure: "Show the pose and the muscles it flexes",
        howToHeading: "How to hit it",
        tipHeading: "Coach's tip",
        yourSelection: { "Your selection (\($0))" },
        addPose: "Add",
        removePose: "Remove",
        choosePoses: "Choose Poses…",
        pickAPose: "Pick at least one pose.",
        dragToReorder: "Drag to change the order.",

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
            switch pose.facing {
            case .side: "Quarter turn. \(pose.title)"
            case .back, .threeQuarterBack: "Turn around. \(pose.title)"
            case .front, .threeQuarterFront: pose.title
            }
        },
        routineDone: "Routine done. Great work",

        cue: englishCue,
        coachScore: { "Score \($0)" },
        coachPoses: "Poses to teach",
        showGhost: "Demonstrate the pose on camera",
        ghostNote: "A faded figure plays the pose over the detection camera, sized to your body, so you can copy it.",
        skipPose: "Next pose",
        coachLessonDone: "All poses done. Great session",
        coachLastShot: "Last shot",
        coachSourceAI: "Apple Intelligence",
        coachSourceRules: "Coach tips",
        coachThreshold: "Shoot at score",
        speakCorrections: "Speak corrections",
        coachInstructions: "You are an experienced bodybuilding posing coach. Reply in English with at most two short sentences: first what was good, then the single most useful correction. Be specific and encouraging. No emojis, no lists.",
        coachPrompt: { pose, score, cues in
            let corrections = cues.isEmpty ? "none" : cues.map { englishCue($0).lowercased() }.joined(separator: "; ")
            return "Pose: \(pose.title). Form score: \(score) of 100. Open corrections: \(corrections). Write feedback for this photo."
        },
        coachFallback: { score, cue in
            cue.map { "Score \(score). Next time: \(englishCue($0).lowercased())." }
                ?? "Score \(score). Clean pose, keep it exactly like this."
        },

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
            case .coach: "KI-Coach"
            }
        },
        modeSummary: { mode in
            switch mode {
            case .instant: "Alle aktiven Kameras lösen aus, sobald du den Auslöser drückst."
            case .timer: "Ein Countdown gibt dir Zeit, zurückzugehen und deine Pose einzunehmen."
            case .routine: "Sagt jede Pose wie ein Kampfrichter an, zählt runter und löst alle Kameras aus. Die Fotos werden nach der Pose benannt."
            case .handSign: "Zeig ein Peace-Zeichen oder heb eine Hand über den Kopf, um den Countdown zu starten. So musst du nie zum Mac zurück."
            case .flexHold: "Geh in eine Pose und halte sie still. FlexCam löst aus und wartet, bis du in die nächste Pose wechselst."
            case .coach: "Bringt dir deine ausgewählten Posen nacheinander bei. Eine blasse Figur macht jede Pose im Kamerabild vor, der Coach bewertet, wie genau du sie triffst, sagt dir, was du korrigieren sollst, und löst aus, wenn die Wertung hoch ist und du stillhältst. Das Feedback zu jedem Foto kommt, wo verfügbar, von Apple Intelligence auf deinem Mac."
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
            case .stepIntoFrame: "Komm ins Bild"
            case let .holdPose(pose): "\(pose.title). Halten"
            case .stepBack: "Rück etwas zurück, damit Kopf und Arme ins Bild passen"
            case let .hitPose(onlyRecognized):
                onlyRecognized ? "Geh in eine Pflichtpose und halte sie" : "Geh in eine Pose und halte sie"
            case let .coachCue(cue): germanCue(cue)
            case let .coachReady(pose): "\(pose.title). Perfekt, halten"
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
            case .custom: "Eigene Posen"
            }
        },
        timePerPose: "Zeit pro Pose",
        callOutPoses: "Posen ansagen",
        holdFor: "Halten für",
        onlyRecognizedPoses: "Nur erkannte Posen",
        showSkeleton: "Erkanntes Skelett zeigen",
        recognitionNote: "Erkennt Double Biceps, Lat Spreads, Side Chest, Abs and Thighs, Most Muscular und lockere Posen, von vorn und von hinten. Fotos einer erkannten Pose werden nach ihr benannt.",

        poseLibrary: "Posen-Bibliothek",
        poseGroup: { germanGroup($0) },
        muscle: { germanMuscle($0) },
        poseGuide: { germanGuide($0) },
        musclesHeading: "Muskeln",
        dragToTurn: "Zum Drehen ziehen",
        showFigure: "Pose und angespannte Muskeln zeigen",
        howToHeading: "So geht's",
        tipHeading: "Tipp vom Coach",
        yourSelection: { "Deine Auswahl (\($0))" },
        addPose: "Hinzufügen",
        removePose: "Entfernen",
        choosePoses: "Posen auswählen…",
        pickAPose: "Wähl mindestens eine Pose aus.",
        dragToReorder: "Zum Umsortieren ziehen.",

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
            switch pose.facing {
            case .side: "Vierteldrehung. \(pose.title)"
            case .back, .threeQuarterBack: "Umdrehen. \(pose.title)"
            case .front, .threeQuarterFront: pose.title
            }
        },
        routineDone: "Routine fertig. Starke Leistung",

        cue: germanCue,
        coachScore: { "Wertung \($0)" },
        coachPoses: "Posen zum Üben",
        showGhost: "Pose im Kamerabild vormachen",
        ghostNote: "Eine blasse Figur macht die Pose über der Erkennungskamera vor, passend zu deiner Größe, damit du sie nachmachen kannst.",
        skipPose: "Nächste Pose",
        coachLessonDone: "Alle Posen geschafft. Starke Session",
        coachLastShot: "Letztes Foto",
        coachSourceAI: "Apple Intelligence",
        coachSourceRules: "Coach-Tipps",
        coachThreshold: "Auslösen ab Wertung",
        speakCorrections: "Korrekturen ansagen",
        coachInstructions: "Du bist ein erfahrener Posing-Coach im Bodybuilding. Antworte auf Deutsch in höchstens zwei kurzen Sätzen: zuerst, was gut war, dann die eine wichtigste Korrektur. Sei konkret und motivierend. Keine Emojis, keine Listen. Posen-Namen bleiben Englisch.",
        coachPrompt: { pose, score, cues in
            let corrections = cues.isEmpty ? "keine" : cues.map(germanCue).joined(separator: "; ")
            return "Pose: \(pose.title). Wertung der Ausführung: \(score) von 100. Offene Korrekturen: \(corrections). Schreib Feedback zu diesem Foto."
        },
        coachFallback: { score, cue in
            cue.map { "Wertung \(score). Beim nächsten Mal: \(germanCue($0))." }
                ?? "Wertung \(score). Saubere Pose, genau so halten."
        },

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

    private static func englishCue(_ cue: FormCue) -> String {
        func your(_ side: Side, _ part: String) -> String {
            switch side {
            case .left: "your left \(part)"
            case .right: "your right \(part)"
            case .both: "both \(part)s"
            }
        }
        return switch cue {
        case .stepBack: "Move back so your head and arms are in frame"
        case .moveToCenter: "Move to the center of the frame"
        case .hitPose: "Get into the pose"
        case .faceCamera: "Face the camera"
        case .turnSideways: "Turn sideways to the camera"
        case .turnAround: "Turn your back to the camera"
        case let .raiseElbow(side): "Raise \(your(side, "elbow"))"
        case let .lowerElbow(side): "Lower \(your(side, "elbow"))"
        case let .elbowOut(side): "Take \(your(side, "elbow")) wider"
        case let .elbowIn(side): "Bring \(your(side, "elbow")) in"
        case let .raiseFist(side): "Raise \(your(side, "fist"))"
        case let .lowerFist(side): "Lower \(your(side, "fist"))"
        case let .fistOut(side): "Move \(your(side, "fist")) out"
        case let .fistIn(side): side == .both ? "Pull your fists together" : "Bring \(your(side, "fist")) in"
        }
    }

    private static func germanCue(_ cue: FormCue) -> String {
        func elbow(_ side: Side) -> String {
            switch side {
            case .left: "deinen linken Ellbogen"
            case .right: "deinen rechten Ellbogen"
            case .both: "beide Ellbogen"
            }
        }
        func fist(_ side: Side) -> String {
            switch side {
            case .left: "deine linke Faust"
            case .right: "deine rechte Faust"
            case .both: "beide Fäuste"
            }
        }
        return switch cue {
        case .stepBack: "Rück zurück, damit Kopf und Arme ins Bild passen"
        case .moveToCenter: "Rück in die Bildmitte"
        case .hitPose: "Geh in die Pose"
        case .faceCamera: "Dreh dich zur Kamera"
        case .turnSideways: "Dreh dich seitlich zur Kamera"
        case .turnAround: "Dreh der Kamera den Rücken zu"
        case let .raiseElbow(side): "Heb \(elbow(side))"
        case let .lowerElbow(side): "Senk \(elbow(side))"
        case let .elbowOut(side): "Nimm \(elbow(side)) weiter nach außen"
        case let .elbowIn(side): "Nimm \(elbow(side)) näher an den Körper"
        case let .raiseFist(side): "Heb \(fist(side))"
        case let .lowerFist(side): "Senk \(fist(side))"
        case let .fistOut(side): "Nimm \(fist(side)) weiter nach außen"
        case let .fistIn(side): side == .both ? "Zieh die Fäuste zusammen" : "Nimm \(fist(side)) zur Mitte"
        }
    }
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
