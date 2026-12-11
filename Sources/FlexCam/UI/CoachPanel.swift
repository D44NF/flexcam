import SwiftUI

/// The AI coach's card on the stage: the pose being taught with its live score and corrections,
/// plus feedback on the last photo.
struct CoachPanel: View {
    /// nil once the lesson is over and only the last feedback is left.
    let target: BodybuildingPose?
    /// Which pose of how many.
    let step: (Int, Int)?
    let report: FormReport?
    let feedback: CoachFeedback?
    let threshold: Int
    let onSkip: (() -> Void)?
    @Environment(\.strings) private var s

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let target {
                HStack(alignment: .top, spacing: 14) {
                    ScoreRing(score: report?.score, threshold: threshold)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            if let step {
                                Text(s.status(.routineProgress(pose: step.0, of: step.1)))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let onSkip {
                                Button(action: onSkip) {
                                    Image(systemName: "forward.end.fill")
                                }
                                .buttonStyle(.borderless)
                                .help(s.skipPose)
                            }
                        }
                        Text(target.title.uppercased())
                            .font(Theme.display(20))
                            .foregroundStyle(Theme.gold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        ForEach(Array((report?.cues ?? []).prefix(2).enumerated()), id: \.offset) { _, cue in
                            Label(s.cue(cue), systemImage: "arrow.turn.down.right")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.white.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            if let feedback {
                if target != nil {
                    Rectangle().fill(Theme.hairline).frame(height: 1)
                }
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("\(s.coachLastShot) · \(feedback.pose.title)")
                        Spacer()
                        Text("\(feedback.score)").monospacedDigit()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    Text(feedback.text)
                        .font(.system(size: 12.5))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(feedback.source == .appleIntelligence ? s.coachSourceAI : s.coachSourceRules)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(16)
        .frame(width: 310, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.hairline))
        .animation(.easeOut(duration: 0.2), value: report)
        .animation(.easeOut(duration: 0.3), value: feedback)
    }
}

/// The form score as a ring that turns gold once it reaches the shooting threshold.
struct ScoreRing: View {
    let score: Int?
    let threshold: Int

    var body: some View {
        let reached = (score ?? 0) >= threshold
        ZStack {
            Circle().stroke(Color.white.opacity(0.12), lineWidth: 6)
            Circle()
                .trim(from: 0, to: CGFloat(score ?? 0) / 100)
                .stroke(reached ? Theme.gold : Color.white.opacity(0.75), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(score.map(String.init) ?? "–")
                .font(Theme.display(26))
                .monospacedDigit()
                .foregroundStyle(reached ? Theme.gold : .white)
        }
        .frame(width: 64, height: 64)
        .animation(.easeOut(duration: 0.25), value: score)
    }
}
