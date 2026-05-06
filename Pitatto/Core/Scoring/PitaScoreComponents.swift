import Foundation

struct PitaScoreComponents: Equatable {
    var faceCountScore: Double
    var edgeSafetyScore: Double
    var positionScore: Double
    var faceSizeScore: Double
    var spacingScore: Double
    var stabilityScore: Double
    var brightnessScore: Double
    var groupCenterX: Double?
    var groupCenterY: Double?
    var medianFaceHeight: Double?

    var totalRawScore: Double {
        faceCountScore + edgeSafetyScore + positionScore + faceSizeScore + spacingScore + stabilityScore + brightnessScore
    }

    var totalScore: Int {
        Int(clamp(totalRawScore.rounded(), 0.0, 100.0))
    }
}
