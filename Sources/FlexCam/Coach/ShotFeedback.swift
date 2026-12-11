import Foundation

struct CoachFeedback: Equatable {
    enum Source: Equatable {
        /// Written by Apple's on-device language model.
        case appleIntelligence
        /// Built from the coach's own corrections when the model isn't available.
        case rules
    }

    let pose: BodybuildingPose
    let score: Int
    let text: String
    let source: Source
}

/// Writes a short note about a photo the coach took.
enum ShotFeedback {
    static func write(pose: BodybuildingPose, report: FormReport, strings: Strings) async -> CoachFeedback {
        let text = strings.coachFallback(report.score, report.cues.first)
        return CoachFeedback(pose: pose, score: report.score, text: text, source: .rules)
    }
}
