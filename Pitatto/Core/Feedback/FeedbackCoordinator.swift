import Foundation

final class FeedbackCoordinator {
    private let audioEngine: AudioFeedbackEngineProtocol
    private let hapticEngine: HapticFeedbackEngineProtocol
    private var lastHapticCueDate: Date?
    private var lastCue: DirectionCue = .none
    private var wasAboveReadyThreshold = false

    init(
        audioEngine: AudioFeedbackEngineProtocol = AudioFeedbackEngine(),
        hapticEngine: HapticFeedbackEngineProtocol = HapticFeedbackEngine()
    ) {
        self.audioEngine = audioEngine
        self.hapticEngine = hapticEngine
    }

    func update(analysis: FrameAnalysis, settings: AppSettings, now: Date = Date()) {
        updateAudio(analysis: analysis, settings: settings)
        updateHaptics(analysis: analysis, settings: settings, now: now)
        lastCue = analysis.directionCue
    }

    func stopAll() {
        audioEngine.stopAll()
        hapticEngine.stopAll()
        lastCue = .none
        lastHapticCueDate = nil
        wasAboveReadyThreshold = false
    }

    func stopForCaptureStart() {
        audioEngine.stopScoreTone()
        hapticEngine.stopAll()
    }

    private func updateAudio(analysis: FrameAnalysis, settings: AppSettings) {
        guard settings.soundFeedbackEnabled else {
            audioEngine.stopAll()
            wasAboveReadyThreshold = false
            return
        }

        if analysis.pitaScore >= FeedbackPatterns.readyCueThreshold {
            audioEngine.stopScoreTone()
            if !wasAboveReadyThreshold {
                audioEngine.playReadyCue()
            }
            wasAboveReadyThreshold = true
            return
        }

        wasAboveReadyThreshold = false
        audioEngine.updateScoreTone(score: analysis.pitaScore)
        if analysis.directionCue != .none, analysis.directionCue != .hold {
            audioEngine.playDirectionCue(analysis.directionCue)
        }
    }

    private func updateHaptics(analysis: FrameAnalysis, settings: AppSettings, now: Date) {
        guard settings.hapticFeedbackEnabled else {
            hapticEngine.stopAll()
            return
        }

        guard analysis.directionCue != .none else { return }
        if analysis.directionCue == lastCue, let lastHapticCueDate, now.timeIntervalSince(lastHapticCueDate) < 0.500 {
            return
        }

        let intensity = hapticIntensity(for: analysis)
        guard let pattern = FeedbackPatterns.hapticPattern(for: analysis.directionCue, intensity: intensity) else { return }
        hapticEngine.play(pattern)
        lastHapticCueDate = now
    }

    private func hapticIntensity(for analysis: FrameAnalysis) -> Double {
        switch analysis.directionCue {
        case .none:
            return 0.0
        case .hold:
            return 0.85
        case .stepBack:
            return 0.75
        case .left, .right, .up, .down:
            return clamp(0.25 + correctionError(for: analysis) * 0.60, 0.25, 0.85)
        }
    }

    private func correctionError(for analysis: FrameAnalysis) -> Double {
        guard !analysis.faces.isEmpty else { return 1.0 }

        switch analysis.directionCue {
        case .left:
            let rightBoundaryError = analysis.faces.map { max(0.0, $0.maxX - PitaScoreConstants.safeMaxX) / 0.10 }.max() ?? 0
            let centerError = analysis.pitaScoreComponents.groupCenterX.map {
                max(0.0, $0 - PitaScoreConstants.idealCenterX) / PitaScoreConstants.idealHorizontalTolerance
            } ?? 0
            return max(rightBoundaryError, centerError)
        case .right:
            let leftBoundaryError = analysis.faces.map { max(0.0, PitaScoreConstants.safeMinX - $0.minX) / 0.10 }.max() ?? 0
            let centerError = analysis.pitaScoreComponents.groupCenterX.map {
                max(0.0, PitaScoreConstants.idealCenterX - $0) / PitaScoreConstants.idealHorizontalTolerance
            } ?? 0
            return max(leftBoundaryError, centerError)
        case .up:
            let bottomBoundaryError = analysis.faces.map { max(0.0, $0.maxY - PitaScoreConstants.safeMaxY) / 0.10 }.max() ?? 0
            let centerError = analysis.pitaScoreComponents.groupCenterY.map {
                max(0.0, $0 - PitaScoreConstants.idealCenterY) / PitaScoreConstants.idealVerticalTolerance
            } ?? 0
            return max(bottomBoundaryError, centerError)
        case .down:
            let topBoundaryError = analysis.faces.map { max(0.0, PitaScoreConstants.safeMinY - $0.minY) / 0.10 }.max() ?? 0
            let centerError = analysis.pitaScoreComponents.groupCenterY.map {
                max(0.0, PitaScoreConstants.idealCenterY - $0) / PitaScoreConstants.idealVerticalTolerance
            } ?? 0
            return max(topBoundaryError, centerError)
        case .none, .stepBack, .hold:
            return 1.0
        }
    }
}
