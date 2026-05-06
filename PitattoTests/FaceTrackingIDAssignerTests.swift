import Foundation
import Testing
@testable import PitaCam

struct FaceTrackingIDAssignerTests {
    @Test func preservesIDForNearestFaceAcrossFrames() {
        let assigner = FaceTrackingIDAssigner()
        let firstFrame = assigner.assignIDs(to: [
            face(x: 0.20, y: 0.20)
        ])

        let secondFrame = assigner.assignIDs(to: [
            face(x: 0.22, y: 0.21)
        ])

        #expect(secondFrame.map { $0.id } == firstFrame.map { $0.id })
    }

    @Test func assignsNewIDWhenFaceMovesBeyondMatchingDistance() {
        let assigner = FaceTrackingIDAssigner(maximumMatchingDistance: 0.05)
        let firstFrame = assigner.assignIDs(to: [
            face(x: 0.20, y: 0.20)
        ])

        let secondFrame = assigner.assignIDs(to: [
            face(x: 0.60, y: 0.60)
        ])

        #expect(secondFrame[0].id != firstFrame[0].id)
    }

    @Test func clearsPreviousFacesWhenNoFaceIsDetected() {
        let assigner = FaceTrackingIDAssigner()
        let firstFrame = assigner.assignIDs(to: [
            face(x: 0.20, y: 0.20)
        ])

        let emptyFrame = assigner.assignIDs(to: [])
        let nextFrame = assigner.assignIDs(to: [
            face(x: 0.20, y: 0.20)
        ])

        #expect(emptyFrame.isEmpty)
        #expect(nextFrame[0].id != firstFrame[0].id)
    }

    private func face(x: Double, y: Double) -> DetectedFace {
        DetectedFace(
            id: 0,
            boundingBox: NormalizedRect(x: x, y: y, width: 0.10, height: 0.10),
            timestamp: Date()
        )
    }
}
