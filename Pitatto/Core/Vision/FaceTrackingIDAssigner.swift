import Foundation

final class FaceTrackingIDAssigner {
    private var previousFaces: [DetectedFace] = []
    private var nextID = 1
    private let maximumMatchingDistance: Double

    init(maximumMatchingDistance: Double = 0.20) {
        self.maximumMatchingDistance = maximumMatchingDistance
    }

    func assignIDs(to faces: [DetectedFace]) -> [DetectedFace] {
        guard !faces.isEmpty else {
            previousFaces = []
            return []
        }

        var matchedPreviousIDs = Set<Int>()
        let assignedFaces = faces.map { face in
            if let previousFace = nearestPreviousFace(to: face, excluding: matchedPreviousIDs) {
                matchedPreviousIDs.insert(previousFace.id)
                return DetectedFace(id: previousFace.id, boundingBox: face.boundingBox, timestamp: face.timestamp)
            }

            let assignedFace = DetectedFace(id: nextID, boundingBox: face.boundingBox, timestamp: face.timestamp)
            nextID += 1
            return assignedFace
        }

        previousFaces = assignedFaces
        return assignedFaces
    }

    private func nearestPreviousFace(to face: DetectedFace, excluding matchedIDs: Set<Int>) -> DetectedFace? {
        previousFaces
            .filter { !matchedIDs.contains($0.id) }
            .map { previousFace in
                (face: previousFace, distance: distance(from: face, to: previousFace))
            }
            .filter { $0.distance <= maximumMatchingDistance }
            .min { $0.distance < $1.distance }?
            .face
    }

    private func distance(from lhs: DetectedFace, to rhs: DetectedFace) -> Double {
        let xDistance = lhs.centerX - rhs.centerX
        let yDistance = lhs.centerY - rhs.centerY
        return sqrt(xDistance * xDistance + yDistance * yDistance)
    }
}
