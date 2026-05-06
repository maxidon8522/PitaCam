import Foundation

struct DirectionCueCalculator {
    func calculateRawCue(
        faces: [DetectedFace],
        expectedFaceCount: Int,
        score: Int,
        timestamp: TimeInterval,
        isAutoCaptureStabilizing: Bool = false
    ) -> DirectionCue {
        if score >= PitaScoreConstants.autoCaptureScoreThreshold {
            return .hold
        }
        if isAutoCaptureStabilizing && score >= PitaScoreConstants.autoCaptureMinimumStableScore {
            return .hold
        }

        guard !faces.isEmpty else { return .stepBack }

        if faces.count < max(expectedFaceCount, 1) {
            return hardDangerCue(for: faces) ?? .stepBack
        }

        if let boundaryCue = safeBoundaryCue(for: faces) {
            return boundaryCue
        }

        guard let groupBounds = unionBounds(for: faces) else {
            return .stepBack
        }

        let horizontalCue = horizontalCue(centerX: groupBounds.centerX)
        let verticalCue = verticalCue(centerY: groupBounds.centerY)

        switch (horizontalCue, verticalCue) {
        case let (horizontal?, nil):
            return horizontal
        case let (nil, vertical?):
            return vertical
        case let (horizontal?, vertical?):
            return cueForBothAxes(horizontal: horizontal, vertical: vertical, centerX: groupBounds.centerX, centerY: groupBounds.centerY, timestamp: timestamp)
        case (nil, nil):
            return .none
        }
    }

    func calculateCue(
        faces: [DetectedFace],
        expectedFaceCount: Int,
        score: Int,
        timestamp: TimeInterval,
        settings: AppSettings,
        isAutoCaptureStabilizing: Bool = false
    ) -> DirectionCue {
        calculateRawCue(
            faces: faces,
            expectedFaceCount: expectedFaceCount,
            score: score,
            timestamp: timestamp,
            isAutoCaptureStabilizing: isAutoCaptureStabilizing
        )
        .applying(settings: settings)
    }

    private func safeBoundaryCue(for faces: [DetectedFace]) -> DirectionCue? {
        if faces.contains(where: { $0.minX < PitaScoreConstants.safeMinX }) {
            return .right
        }
        if faces.contains(where: { $0.maxX > PitaScoreConstants.safeMaxX }) {
            return .left
        }
        if faces.contains(where: { $0.minY < PitaScoreConstants.safeMinY }) {
            return .down
        }
        if faces.contains(where: { $0.maxY > PitaScoreConstants.safeMaxY }) {
            return .up
        }
        return nil
    }

    private func hardDangerCue(for faces: [DetectedFace]) -> DirectionCue? {
        if faces.contains(where: { $0.minX < PitaScoreConstants.hardDangerMinX }) {
            return .right
        }
        if faces.contains(where: { $0.maxX > PitaScoreConstants.hardDangerMaxX }) {
            return .left
        }
        if faces.contains(where: { $0.minY < PitaScoreConstants.hardDangerMinY }) {
            return .down
        }
        if faces.contains(where: { $0.maxY > PitaScoreConstants.hardDangerMaxY }) {
            return .up
        }
        return nil
    }

    private func horizontalCue(centerX: Double) -> DirectionCue? {
        if centerX < 0.42 {
            return .right
        }
        if centerX > 0.58 {
            return .left
        }
        return nil
    }

    private func verticalCue(centerY: Double) -> DirectionCue? {
        if centerY < 0.36 {
            return .down
        }
        if centerY > 0.62 {
            return .up
        }
        return nil
    }

    private func cueForBothAxes(
        horizontal: DirectionCue,
        vertical: DirectionCue,
        centerX: Double,
        centerY: Double,
        timestamp: TimeInterval
    ) -> DirectionCue {
        let horizontalError = abs(centerX - PitaScoreConstants.idealCenterX) / PitaScoreConstants.idealHorizontalTolerance
        let verticalError = abs(centerY - PitaScoreConstants.idealCenterY) / PitaScoreConstants.idealVerticalTolerance

        let alternationIndex = Int(floor(timestamp / 0.8))
        let primaryCue = horizontalError >= verticalError ? horizontal : vertical
        let secondaryCue = horizontalError >= verticalError ? vertical : horizontal
        return alternationIndex.isMultiple(of: 2) ? primaryCue : secondaryCue
    }

    private func unionBounds(for faces: [DetectedFace]) -> NormalizedRect? {
        guard let first = faces.first else { return nil }

        let minX = faces.dropFirst().reduce(first.minX) { min($0, $1.minX) }
        let minY = faces.dropFirst().reduce(first.minY) { min($0, $1.minY) }
        let maxX = faces.dropFirst().reduce(first.maxX) { max($0, $1.maxX) }
        let maxY = faces.dropFirst().reduce(first.maxY) { max($0, $1.maxY) }

        return NormalizedRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}
