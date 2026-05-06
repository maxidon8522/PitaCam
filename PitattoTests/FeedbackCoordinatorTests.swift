import Foundation
import Testing
@testable import PitaCam

struct FeedbackCoordinatorTests {
    @Test func soundOffStopsAudioAndDoesNotPlayCue() {
        let audio = MockAudioFeedbackEngine()
        let haptic = MockHapticFeedbackEngine()
        let coordinator = FeedbackCoordinator(audioEngine: audio, hapticEngine: haptic)
        var settings = AppSettings.default
        settings.soundFeedbackEnabled = false

        coordinator.update(analysis: analysis(cue: .right), settings: settings, now: Date(timeIntervalSince1970: 0))

        #expect(audio.didStopAll)
        #expect(audio.updatedScores.isEmpty)
        #expect(audio.playedCues.isEmpty)
        #expect(haptic.playedPatterns.count == 1)
    }

    @Test func hapticOffStopsHapticsAndDoesNotPlayPattern() {
        let audio = MockAudioFeedbackEngine()
        let haptic = MockHapticFeedbackEngine()
        let coordinator = FeedbackCoordinator(audioEngine: audio, hapticEngine: haptic)
        var settings = AppSettings.default
        settings.hapticFeedbackEnabled = false

        coordinator.update(analysis: analysis(cue: .right), settings: settings, now: Date(timeIntervalSince1970: 0))

        #expect(haptic.didStopAll)
        #expect(haptic.playedPatterns.isEmpty)
        #expect(audio.updatedScores == [analysis(cue: .right).pitaScore])
        #expect(audio.playedCues == [.right])
    }

    @Test func readyCuePlaysOnceWhenScoreCrosses88AndThenAudioStaysSilent() {
        let audio = MockAudioFeedbackEngine()
        let coordinator = FeedbackCoordinator(audioEngine: audio, hapticEngine: MockHapticFeedbackEngine())
        let settings = AppSettings.default

        coordinator.update(analysis: analysis(score: 87, cue: .left), settings: settings, now: Date(timeIntervalSince1970: 0))
        coordinator.update(analysis: analysis(score: 88, cue: .hold), settings: settings, now: Date(timeIntervalSince1970: 0.1))
        coordinator.update(analysis: analysis(score: 92, cue: .hold), settings: settings, now: Date(timeIntervalSince1970: 0.2))

        #expect(audio.updatedScores == [87])
        #expect(audio.playedReadyCueCount == 1)
        #expect(audio.didStopScoreTone)
        #expect(audio.playedCues == [.left])
    }

    @Test func readyCueCanPlayAgainAfterScoreDropsBelow88() {
        let audio = MockAudioFeedbackEngine()
        let coordinator = FeedbackCoordinator(audioEngine: audio, hapticEngine: MockHapticFeedbackEngine())
        let settings = AppSettings.default

        coordinator.update(analysis: analysis(score: 88, cue: .hold), settings: settings, now: Date(timeIntervalSince1970: 0))
        coordinator.update(analysis: analysis(score: 87, cue: .left), settings: settings, now: Date(timeIntervalSince1970: 0.1))
        coordinator.update(analysis: analysis(score: 89, cue: .hold), settings: settings, now: Date(timeIntervalSince1970: 0.2))

        #expect(audio.playedReadyCueCount == 2)
        #expect(audio.updatedScores == [87])
    }

    @Test func soundOffDoesNotPlayReadyCue() {
        let audio = MockAudioFeedbackEngine()
        let coordinator = FeedbackCoordinator(audioEngine: audio, hapticEngine: MockHapticFeedbackEngine())
        var settings = AppSettings.default
        settings.soundFeedbackEnabled = false

        coordinator.update(analysis: analysis(score: 90, cue: .hold), settings: settings, now: Date(timeIntervalSince1970: 0))

        #expect(audio.didStopAll)
        #expect(audio.playedReadyCueCount == 0)
        #expect(audio.updatedScores.isEmpty)
        #expect(audio.playedCues.isEmpty)
    }

    @Test func captureStartStopsScoreTone() {
        let audio = MockAudioFeedbackEngine()
        let haptic = MockHapticFeedbackEngine()
        let coordinator = FeedbackCoordinator(audioEngine: audio, hapticEngine: haptic)

        coordinator.stopForCaptureStart()

        #expect(audio.didStopScoreTone)
        #expect(haptic.didStopAll)
    }

    @Test func holdCuePlaysHapticWhenHapticsAreEnabled() {
        let haptic = MockHapticFeedbackEngine()
        let coordinator = FeedbackCoordinator(audioEngine: MockAudioFeedbackEngine(), hapticEngine: haptic)

        coordinator.update(analysis: analysis(score: 90, cue: .hold), settings: .default, now: Date(timeIntervalSince1970: 0))

        #expect(haptic.playedPatterns.count == 1)
    }

    private func analysis(cue: DirectionCue) -> FrameAnalysis {
        analysis(score: nil, cue: cue)
    }

    private func analysis(score: Int?, cue: DirectionCue) -> FrameAnalysis {
        let face = testFace(id: 1, x: 0.82, y: 0.40, width: 0.12, height: 0.12)
        let components: PitaScoreComponents
        if let score {
            components = PitaScoreComponents(
                faceCountScore: Double(score),
                edgeSafetyScore: 0,
                positionScore: 0,
                faceSizeScore: 0,
                spacingScore: 0,
                stabilityScore: 0,
                brightnessScore: 0,
                groupCenterX: 0.50,
                groupCenterY: 0.48,
                medianFaceHeight: 0.12
            )
        } else {
            components = PitaScoreCalculator().calculate(
                faces: [face],
                expectedFaceCount: 1,
                brightness: 0.50,
                angularVelocityMagnitude: 0.0,
                averageFaceCenterMovement: 0.0
            )
        }
        return FrameAnalysis(
            faces: [face],
            detectedFaceCount: 1,
            expectedFaceCount: 1,
            pitaScoreComponents: components,
            directionCue: cue,
            timestamp: Date(timeIntervalSince1970: 0)
        )
    }
}

private final class MockAudioFeedbackEngine: AudioFeedbackEngineProtocol {
    var updatedScores: [Int] = []
    var playedCues: [DirectionCue] = []
    var playedReadyCueCount = 0
    var didStopScoreTone = false
    var didStopAll = false

    func updateScoreTone(score: Int) {
        updatedScores.append(score)
    }

    func playDirectionCue(_ cue: DirectionCue) {
        playedCues.append(cue)
    }

    func playReadyCue() {
        playedReadyCueCount += 1
    }

    func stopScoreTone() {
        didStopScoreTone = true
    }

    func stopAll() {
        didStopAll = true
    }
}

private final class MockHapticFeedbackEngine: HapticFeedbackEngineProtocol {
    var playedPatterns: [HapticFeedbackPattern] = []
    var didStopAll = false

    func play(_ pattern: HapticFeedbackPattern) {
        playedPatterns.append(pattern)
    }

    func stopAll() {
        didStopAll = true
    }
}
