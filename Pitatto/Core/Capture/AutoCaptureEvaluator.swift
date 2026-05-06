import Foundation

enum AutoCaptureEvaluation: Equatable {
    case none
    case trigger
}

struct AutoCaptureEvaluator {
    private(set) var state: AutoCaptureState = .idle

    var isStabilizing: Bool {
        state.isStabilizing
    }

    mutating func evaluate(
        analysis: FrameAnalysis,
        settings: AppSettings,
        isResultPreviewActive: Bool
    ) -> AutoCaptureEvaluation {
        guard settings.autoCaptureEnabled, !isResultPreviewActive else {
            if !state.hasTriggered {
                state = .idle
            }
            return .none
        }

        guard !state.hasTriggered else { return .none }

        let detectedEnoughFaces = analysis.detectedFaceCount >= max(analysis.expectedFaceCount, 1)
        let stableContinuation = analysis.pitaScore >= PitaScoreConstants.autoCaptureMinimumStableScore
            && analysis.directionCue == .hold
            && detectedEnoughFaces

        guard stableContinuation else {
            state = .idle
            return .none
        }

        switch state {
        case .idle:
            if analysis.pitaScore >= PitaScoreConstants.autoCaptureScoreThreshold {
                state = .stabilizing(startedAt: analysis.timestamp)
            }
            return .none
        case let .stabilizing(startedAt):
            let stableDuration = analysis.timestamp.timeIntervalSince(startedAt)
            guard stableDuration >= PitaScoreConstants.autoCaptureRequiredStableDuration else {
                return .none
            }
            state = .triggered(triggeredAt: analysis.timestamp)
            return .trigger
        case .triggered:
            return .none
        }
    }

    mutating func resetForRetake() {
        state = .idle
    }
}
