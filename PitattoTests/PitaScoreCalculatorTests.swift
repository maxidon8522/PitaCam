import Foundation
import Testing
@testable import PitaCam

struct PitaScoreCalculatorTests {
    private let calculator = PitaScoreCalculator()

    @Test func faceCountScoreUsesExpectedCountRatio() {
        let result = calculator.calculate(
            faces: [
                testFace(id: 1, x: 0.30, y: 0.40, width: 0.12, height: 0.14),
                testFace(id: 2, x: 0.55, y: 0.40, width: 0.12, height: 0.14)
            ],
            expectedFaceCount: 4,
            brightness: 0.50,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        #expect(abs(result.faceCountScore - 12.5) < 0.0001)
    }

    @Test func safeCenteredFaceScoresHighForEdgeAndPosition() {
        let result = calculator.calculate(
            faces: [testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)],
            expectedFaceCount: 1,
            brightness: 0.50,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        #expect(result.edgeSafetyScore > 18)
        #expect(result.positionScore > 18)
        #expect(result.totalScore <= 100)
        #expect(result.totalScore >= 90)
    }

    @Test func hardDangerZoneCapsEdgeSafetyScore() {
        let result = calculator.calculate(
            faces: [testFace(id: 1, x: 0.05, y: 0.40, width: 0.12, height: 0.14)],
            expectedFaceCount: 1,
            brightness: 0.50,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        #expect(result.edgeSafetyScore <= 5)
    }

    @Test func noFacesProducesLowTotalScoreWithoutCrashing() {
        let result = calculator.calculate(
            faces: [],
            expectedFaceCount: 3,
            brightness: 0.50,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        #expect(result.totalScore < 30)
        #expect(result.groupCenterX == nil)
        #expect(result.groupCenterY == nil)
        #expect(result.medianFaceHeight == nil)
    }

    @Test func scoreIsClampedToZeroThroughOneHundred() {
        let result = calculator.calculate(
            faces: [testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)],
            expectedFaceCount: 0,
            brightness: 0.50,
            angularVelocityMagnitude: 0.0,
            averageFaceCenterMovement: 0.0
        )

        #expect((0...100).contains(result.totalScore))
    }

    @Test func spacingScorePenalizesCrowdedFaces() {
        let result = calculator.calculate(
            faces: [
                testFace(id: 1, x: 0.40, y: 0.40, width: 0.20, height: 0.14),
                testFace(id: 2, x: 0.46, y: 0.40, width: 0.20, height: 0.14)
            ],
            expectedFaceCount: 2,
            brightness: 0.50,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        #expect(abs(result.spacingScore - 4.0) < 0.0001)
    }

    @Test func unstableMotionZerosStabilityScore() {
        let result = calculator.calculate(
            faces: [testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)],
            expectedFaceCount: 1,
            brightness: 0.50,
            angularVelocityMagnitude: 1.30,
            averageFaceCenterMovement: 0.010
        )

        #expect(result.stabilityScore == 0)
    }

    @Test func extremeBrightnessZerosBrightnessScore() {
        let result = calculator.calculate(
            faces: [testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)],
            expectedFaceCount: 1,
            brightness: 0.95,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        #expect(result.brightnessScore == 0)
    }
}
