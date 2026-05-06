import Foundation
import UIKit

struct CaptureResult: Identifiable {
    let id: UUID
    let image: UIImage
    let pitaScore: Int?
    let detectedFaceCount: Int
    let expectedFaceCount: Int
    let capturedAt: Date
    let capturedByAuto: Bool
    let shouldShowPitaScore: Bool

    init(
        id: UUID = UUID(),
        image: UIImage,
        pitaScore: Int?,
        detectedFaceCount: Int,
        expectedFaceCount: Int,
        capturedAt: Date,
        capturedByAuto: Bool,
        shouldShowPitaScore: Bool
    ) {
        self.id = id
        self.image = image
        self.pitaScore = pitaScore
        self.detectedFaceCount = detectedFaceCount
        self.expectedFaceCount = expectedFaceCount
        self.capturedAt = capturedAt
        self.capturedByAuto = capturedByAuto
        self.shouldShowPitaScore = shouldShowPitaScore
    }
}
