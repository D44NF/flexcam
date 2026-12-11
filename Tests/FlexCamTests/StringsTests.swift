import XCTest
@testable import FlexCam

final class StringsTests: XCTestCase {
    func testStatusMessagesInBothLanguages() {
        XCTAssertEqual(Strings.english.status(.routineProgress(pose: 2, of: 8)), "Pose 2 of 8")
        XCTAssertEqual(Strings.german.status(.routineProgress(pose: 2, of: 8)), "Pose 2 von 8")
        XCTAssertEqual(Strings.english.status(.holdPose(.frontDoubleBiceps)), "Front double biceps. Hold it")
        XCTAssertEqual(Strings.german.status(.holdPose(.frontDoubleBiceps)), "Front double biceps. Halten")
    }

    func testPeaceSignWithoutCountdownSaysItShootsRightAway() {
        XCTAssertEqual(Strings.english.status(.showPeaceSign(countdown: 0)), "Show a peace sign or raise a hand to take a photo")
        XCTAssertEqual(Strings.german.status(.showPeaceSign(countdown: 5)), "Zeig ein Peace-Zeichen oder heb eine Hand für einen 5-Sekunden-Countdown")
    }

    func testPluralsAndCallouts() {
        XCTAssertEqual(Strings.english.camerasLive(1), "1 camera live")
        XCTAssertEqual(Strings.german.camerasLive(3), "3 Kameras aktiv")
        XCTAssertEqual(Strings.english.callout(.backLatSpread), "Turn around. Back lat spread")
        XCTAssertEqual(Strings.german.callout(.sideRelaxed), "Vierteldrehung. Side relaxed")
    }

    func testCoachFeedbackWithoutTheModel() {
        XCTAssertEqual(Strings.english.coachFallback(80, .raiseElbow(.left)), "Score 80. Next time: raise your left elbow.")
        XCTAssertEqual(Strings.german.coachFallback(96, nil), "Wertung 96. Saubere Pose, genau so halten.")
    }

    func testCorrectionsNameTheArm() {
        XCTAssertEqual(Strings.english.cue(.raiseElbow(.both)), "Raise both elbows")
        XCTAssertEqual(Strings.english.cue(.fistIn(.both)), "Pull your fists together")
        XCTAssertEqual(Strings.german.cue(.raiseFist(.left)), "Heb deine linke Faust")
        XCTAssertEqual(Strings.german.cue(.elbowOut(.right)), "Nimm deinen rechten Ellbogen weiter nach außen")
    }

    func testCoachPromptCarriesPoseScoreAndCorrections() {
        let prompt = Strings.german.coachPrompt(.frontLatSpread, 72, [.elbowOut(.both), .stepBack])
        XCTAssertTrue(prompt.contains("Front lat spread"))
        XCTAssertTrue(prompt.contains("72 von 100"))
        XCTAssertTrue(prompt.contains("beide Ellbogen weiter nach außen"))
        XCTAssertTrue(Strings.german.coachInstructions.contains("auf Deutsch"))
        XCTAssertTrue(Strings.english.coachInstructions.contains("in English"))
    }

    func testExplicitLanguagesIgnoreTheSystemLanguage() {
        XCTAssertEqual(AppLanguage.german.resolved, .german)
        XCTAssertEqual(AppLanguage.english.resolved, .english)
        XCTAssertNotEqual(AppLanguage.system.resolved, .system)
    }
}
