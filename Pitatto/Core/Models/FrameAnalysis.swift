import Foundation

struct FrameAnalysis: Equatable {
    var faces: [DetectedFace]
    var detectedFaceCount: Int
    var expectedFaceCount: Int
    var pitaScoreComponents: PitaScoreComponents
    var directionCue: DirectionCue
    var timestamp: Date

    var pitaScore: Int {
        pitaScoreComponents.totalScore
    }
}
