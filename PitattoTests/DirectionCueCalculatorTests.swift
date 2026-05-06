import Foundation
import Testing
@testable import PitaCam

struct DirectionCueCalculatorTests {
    private let calculator = DirectionCueCalculator()

    @Test func noFacesReturnsStepBack() {
        #expect(calculator.calculateRawCue(faces: [], expectedFaceCount: 1, score: 0, timestamp: 0) == .stepBack)
    }

    @Test func missingExpectedPeopleReturnsStepBackWhenFacesAreSafe() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)],
            expectedFaceCount: 2,
            score: 70,
            timestamp: 0
        )

        #expect(cue == .stepBack)
    }

    @Test func leftSafeBoundaryViolationCuesRight() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.08, y: 0.40, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0
        )

        #expect(cue == .right)
    }

    @Test func highScoreReturnsHoldBeforeBoundaryCue() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.02, y: 0.40, width: 0.12, height: 0.14)],
            expectedFaceCount: 2,
            score: 85,
            timestamp: 0
        )

        #expect(cue == .hold)
    }

    @Test func missingExpectedPeopleIgnoresSafeBoundaryViolation() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.08, y: 0.40, width: 0.12, height: 0.14)],
            expectedFaceCount: 2,
            score: 60,
            timestamp: 0
        )

        #expect(cue == .stepBack)
    }

    @Test func missingExpectedPeopleShowsHardDangerBoundaryCue() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.02, y: 0.40, width: 0.12, height: 0.14)],
            expectedFaceCount: 2,
            score: 60,
            timestamp: 0
        )

        #expect(cue == .right)
    }

    @Test func rightSafeBoundaryViolationCuesLeft() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.82, y: 0.40, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0
        )

        #expect(cue == .left)
    }

    @Test func topSafeBoundaryViolationCuesDown() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.43, y: 0.10, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0
        )

        #expect(cue == .down)
    }

    @Test func bottomSafeBoundaryViolationCuesUp() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.43, y: 0.74, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0
        )

        #expect(cue == .up)
    }

    @Test func highScoreReturnsHoldWhenExpectedCountSatisfied() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)],
            expectedFaceCount: 1,
            score: 92,
            timestamp: 0
        )

        #expect(cue == .hold)
    }

    @Test func scoreBelowAutoCaptureThresholdDoesNotHoldWhenNotStabilizing() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.20, y: 0.41, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 84,
            timestamp: 0
        )

        #expect(cue != .hold)
    }

    @Test func scoreBelowAutoCaptureThresholdUsesNormalCueWhenNotStabilizing() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.20, y: 0.41, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 84,
            timestamp: 0,
            isAutoCaptureStabilizing: false
        )

        #expect(cue == .right)
    }

    @Test func stabilizingScoreAtThresholdMaintainsHold() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.20, y: 0.41, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 85,
            timestamp: 0,
            isAutoCaptureStabilizing: true
        )

        #expect(cue == .hold)
    }

    @Test func stabilizingScoreBelowThresholdDoesNotHold() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.20, y: 0.41, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 84,
            timestamp: 0,
            isAutoCaptureStabilizing: true
        )

        #expect(cue == .right)
    }

    @Test func scoreAtAutoCaptureThresholdHoldsRegardlessOfStabilizingState() {
        let notStabilizingCue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.20, y: 0.41, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 85,
            timestamp: 0,
            isAutoCaptureStabilizing: false
        )
        let stabilizingCue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.20, y: 0.41, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 85,
            timestamp: 0,
            isAutoCaptureStabilizing: true
        )

        #expect(notStabilizingCue == .hold)
        #expect(stabilizingCue == .hold)
    }

    @Test func offCenterGroupUsesIdealCenterThresholds() {
        let cue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.20, y: 0.41, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0
        )

        #expect(cue == .right)
    }

    @Test func bothAxesAlternateWhenErrorsAreSimilar() {
        let earlyCue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.28, y: 0.20, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0
        )
        let laterCue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.28, y: 0.20, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0.9
        )

        #expect(earlyCue != laterCue)
    }

    @Test func bothAxesAlternateEvenWhenOneAxisHasLargerError() {
        let earlyCue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.16, y: 0.20, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0
        )
        let laterCue = calculator.calculateRawCue(
            faces: [testFace(id: 1, x: 0.16, y: 0.20, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            score: 60,
            timestamp: 0.9
        )

        #expect(earlyCue == .right)
        #expect(laterCue == .down)
    }
}
