/// What the stage tells the athlete right now. Views turn it into text in the app language.
enum StatusMessage: Equatable {
    case routineProgress(pose: Int, of: Int)
    case pressToStart
    case lowerHand
    /// A countdown of 0 means the sign fires the shutter right away.
    case showPeaceSign(countdown: Int)
    case moveToNextPose
    case stepIntoFrame
    case holdPose(BodybuildingPose)
    case stepBack
    case hitPose(onlyRecognized: Bool)
    case coachCue(FormCue)
    case coachReady(BodybuildingPose)
}

/// What pressing the shutter does in the current state.
enum ShutterAction: Equatable {
    case cancel, takePhoto, startTimer, startRoutine, startWatching, stopWatching
}
