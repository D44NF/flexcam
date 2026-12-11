import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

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

/// Writes a short note about a photo the coach took. Uses the on-device model when the Mac has
/// Apple Intelligence; nothing leaves the Mac either way.
enum ShotFeedback {
    static func write(pose: BodybuildingPose, report: FormReport, strings: Strings) async -> CoachFeedback {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *),
           let text = await onDevice(prompt: strings.coachPrompt(pose, report.score, report.cues),
                                     instructions: strings.coachInstructions) {
            return CoachFeedback(pose: pose, score: report.score, text: text, source: .appleIntelligence)
        }
        #endif
        let text = strings.coachFallback(report.score, report.cues.first)
        return CoachFeedback(pose: pose, score: report.score, text: text, source: .rules)
    }

    #if canImport(FoundationModels)
    @available(macOS 26.0, *)
    private static func onDevice(prompt: String, instructions: String) async -> String? {
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        let session = LanguageModelSession(instructions: instructions)
        guard let response = try? await session.respond(to: prompt) else { return nil }
        let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
    #endif
}
