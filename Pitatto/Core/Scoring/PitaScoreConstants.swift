import Foundation

enum PitaScoreConstants {
    static let safeMinX = 0.10
    static let safeMaxX = 0.90
    static let safeMinY = 0.12
    static let safeMaxY = 0.82

    static let idealCenterX = 0.50
    static let idealCenterY = 0.48
    static let idealHorizontalTolerance = 0.12
    static let idealVerticalTolerance = 0.14

    static let hardDangerMinX = 0.06
    static let hardDangerMaxX = 0.94
    static let hardDangerMinY = 0.08
    static let hardDangerMaxY = 0.88

    static let faceCountMaxScore = 25.0
    static let edgeSafetyMaxScore = 20.0
    static let positionMaxScore = 20.0
    static let faceSizeMaxScore = 10.0
    static let spacingMaxScore = 10.0
    static let stabilityMaxScore = 10.0
    static let brightnessMaxScore = 5.0

    static let idealMedianFaceHeight = 0.14
    static let faceHeightMinimum = 0.07
    static let faceHeightFullMinimum = 0.10
    static let faceHeightFullMaximum = 0.18
    static let faceHeightMaximum = 0.24

    static let spacingTightMultiplier = 0.55
    static let spacingGoodMultiplier = 0.90
    static let spacingTightScore = 4.0

    static let stabilityAngularFull = 0.35
    static let stabilityAngularZero = 1.20
    static let stabilityMovementFull = 0.025
    static let stabilityMovementZero = 0.080

    static let brightnessFullMinimum = 0.25
    static let brightnessFullMaximum = 0.78
    static let brightnessZeroMinimum = 0.12
    static let brightnessZeroMaximum = 0.92

    static let autoCaptureScoreThreshold = 85
    static let autoCaptureRequiredStableDuration = 0.8
    static let autoCaptureMinimumStableScore = 85
}
