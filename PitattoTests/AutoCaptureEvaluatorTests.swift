import Foundation
import Testing
@testable import PitaCam

struct AutoCaptureEvaluatorTests {
    @Test func scoreAtThresholdStartsStableTimerWithoutTriggeringImmediately() {
        var evaluator = AutoCaptureEvaluator()
        let result = evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.0),
            settings: .default,
            isResultPreviewActive: false
        )

        #expect(result == .none)
        #expect(evaluator.state.isStabilizing)
    }

    @Test func stableConditionsForRequiredDurationTriggerOnce() {
        var evaluator = AutoCaptureEvaluator()

        #expect(evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.0),
            settings: .default,
            isResultPreviewActive: false
        ) == .none)
        #expect(evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.7),
            settings: .default,
            isResultPreviewActive: false
        ) == .none)
        #expect(evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.8),
            settings: .default,
            isResultPreviewActive: false
        ) == .trigger)
        #expect(evaluator.evaluate(
            analysis: analysis(score: 100, cue: .hold, timestamp: 101.8),
            settings: .default,
            isResultPreviewActive: false
        ) == .none)
    }

    @Test func scoreBelowMinimumStableScoreResetsTimer() {
        var evaluator = AutoCaptureEvaluator()

        _ = evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.0),
            settings: .default,
            isResultPreviewActive: false
        )
        #expect(evaluator.evaluate(
            analysis: analysis(score: 84, cue: .hold, timestamp: 100.4),
            settings: .default,
            isResultPreviewActive: false
        ) == .none)
        #expect(evaluator.state == .idle)
    }

    @Test func nonHoldCueResetsTimer() {
        var evaluator = AutoCaptureEvaluator()

        _ = evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.0),
            settings: .default,
            isResultPreviewActive: false
        )
        #expect(evaluator.evaluate(
            analysis: analysis(score: 86, cue: .left, timestamp: 100.4),
            settings: .default,
            isResultPreviewActive: false
        ) == .none)
        #expect(evaluator.state == .idle)
    }

    @Test func insufficientDetectedFacesResetTimer() {
        var evaluator = AutoCaptureEvaluator()

        _ = evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, detectedFaceCount: 2, expectedFaceCount: 2, timestamp: 100.0),
            settings: .default,
            isResultPreviewActive: false
        )
        #expect(evaluator.evaluate(
            analysis: analysis(score: 86, cue: .hold, detectedFaceCount: 1, expectedFaceCount: 2, timestamp: 100.4),
            settings: .default,
            isResultPreviewActive: false
        ) == .none)
        #expect(evaluator.state == .idle)
    }

    @Test func autoCaptureDisabledOrPreviewActiveDoesNotTrigger() {
        var disabledSettings = AppSettings.default
        disabledSettings.autoCaptureEnabled = false
        var evaluator = AutoCaptureEvaluator()

        #expect(evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.0),
            settings: disabledSettings,
            isResultPreviewActive: false
        ) == .none)
        #expect(evaluator.state == .idle)

        #expect(evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.0),
            settings: .default,
            isResultPreviewActive: true
        ) == .none)
        #expect(evaluator.state == .idle)
    }

    @Test func resetForRetakeAllowsNewStableCycle() {
        var evaluator = AutoCaptureEvaluator()

        _ = evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.0),
            settings: .default,
            isResultPreviewActive: false
        )
        #expect(evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 100.8),
            settings: .default,
            isResultPreviewActive: false
        ) == .trigger)

        evaluator.resetForRetake()

        #expect(evaluator.state == .idle)
        #expect(evaluator.evaluate(
            analysis: analysis(score: 85, cue: .hold, timestamp: 101.0),
            settings: .default,
            isResultPreviewActive: false
        ) == .none)
        #expect(evaluator.state.isStabilizing)
    }

    private func analysis(
        score: Int,
        cue: DirectionCue,
        detectedFaceCount: Int = 1,
        expectedFaceCount: Int = 1,
        timestamp: TimeInterval
    ) -> FrameAnalysis {
        FrameAnalysis(
            faces: [],
            detectedFaceCount: detectedFaceCount,
            expectedFaceCount: expectedFaceCount,
            pitaScoreComponents: PitaScoreComponents(
                faceCountScore: Double(score),
                edgeSafetyScore: 0,
                positionScore: 0,
                faceSizeScore: 0,
                spacingScore: 0,
                stabilityScore: 0,
                brightnessScore: 0,
                groupCenterX: nil,
                groupCenterY: nil,
                medianFaceHeight: nil
            ),
            directionCue: cue,
            timestamp: Date(timeIntervalSince1970: timestamp)
        )
    }
}
