import Foundation

struct PitaScoreCalculator {
    func calculate(
        faces: [DetectedFace],
        expectedFaceCount: Int,
        brightness: Double,
        angularVelocityMagnitude: Double,
        averageFaceCenterMovement: Double
    ) -> PitaScoreComponents {
        let expectedCount = max(expectedFaceCount, 1)
        let groupBounds = unionBounds(for: faces)
        let medianFaceHeight = median(faces.map(\.height))

        return PitaScoreComponents(
            faceCountScore: faceCountScore(detectedCount: faces.count, expectedCount: expectedCount),
            edgeSafetyScore: edgeSafetyScore(faces: faces),
            positionScore: positionScore(groupBounds: groupBounds),
            faceSizeScore: faceSizeScore(medianFaceHeight: medianFaceHeight),
            spacingScore: spacingScore(faces: faces),
            stabilityScore: stabilityScore(
                angularVelocityMagnitude: angularVelocityMagnitude,
                averageFaceCenterMovement: averageFaceCenterMovement
            ),
            brightnessScore: brightnessScore(luminance: brightness),
            groupCenterX: groupBounds?.centerX,
            groupCenterY: groupBounds?.centerY,
            medianFaceHeight: medianFaceHeight
        )
    }

    private func faceCountScore(detectedCount: Int, expectedCount: Int) -> Double {
        PitaScoreConstants.faceCountMaxScore * min(Double(detectedCount) / Double(expectedCount), 1.0)
    }

    private func edgeSafetyScore(faces: [DetectedFace]) -> Double {
        guard !faces.isEmpty else { return 0 }

        let minMargin = faces.map { face in
            min(
                face.minX - PitaScoreConstants.safeMinX,
                PitaScoreConstants.safeMaxX - face.maxX,
                face.minY - PitaScoreConstants.safeMinY,
                PitaScoreConstants.safeMaxY - face.maxY
            )
        }.min() ?? 0

        var score = PitaScoreConstants.edgeSafetyMaxScore * clamp((minMargin + 0.08) / 0.16, 0.0, 1.0)
        if faces.contains(where: isInHardDangerZone) {
            score = min(score, 5.0)
        }
        return score
    }

    private func positionScore(groupBounds: NormalizedRect?) -> Double {
        guard let groupBounds else { return 0 }

        let xError = abs(groupBounds.centerX - PitaScoreConstants.idealCenterX) / 0.25
        let yError = abs(groupBounds.centerY - PitaScoreConstants.idealCenterY) / 0.28
        let positionError = min(1.0, sqrt((xError * xError + yError * yError) / 2.0))
        return PitaScoreConstants.positionMaxScore * (1.0 - positionError)
    }

    private func faceSizeScore(medianFaceHeight: Double?) -> Double {
        guard let medianFaceHeight else { return 0 }

        if (PitaScoreConstants.faceHeightFullMinimum...PitaScoreConstants.faceHeightFullMaximum).contains(medianFaceHeight) {
            return PitaScoreConstants.faceSizeMaxScore
        }

        if medianFaceHeight < PitaScoreConstants.faceHeightMinimum || medianFaceHeight > PitaScoreConstants.faceHeightMaximum {
            return 0
        }

        if medianFaceHeight < PitaScoreConstants.faceHeightFullMinimum {
            let progress = (medianFaceHeight - PitaScoreConstants.faceHeightMinimum)
                / (PitaScoreConstants.faceHeightFullMinimum - PitaScoreConstants.faceHeightMinimum)
            return PitaScoreConstants.faceSizeMaxScore * clamp(progress, 0.0, 1.0)
        }

        let progress = (PitaScoreConstants.faceHeightMaximum - medianFaceHeight)
            / (PitaScoreConstants.faceHeightMaximum - PitaScoreConstants.faceHeightFullMaximum)
        return PitaScoreConstants.faceSizeMaxScore * clamp(progress, 0.0, 1.0)
    }

    private func spacingScore(faces: [DetectedFace]) -> Double {
        guard !faces.isEmpty else { return 0 }
        guard faces.count > 1 else { return PitaScoreConstants.spacingMaxScore }

        let averageFaceWidth = faces.map(\.width).reduce(0, +) / Double(faces.count)
        guard averageFaceWidth > 0 else { return 0 }

        var minimumPairDistance = Double.greatestFiniteMagnitude
        for leftIndex in faces.indices {
            for rightIndex in faces.indices where rightIndex > leftIndex {
                let xDistance = faces[leftIndex].centerX - faces[rightIndex].centerX
                let yDistance = faces[leftIndex].centerY - faces[rightIndex].centerY
                minimumPairDistance = min(minimumPairDistance, sqrt(xDistance * xDistance + yDistance * yDistance))
            }
        }

        let tightDistance = PitaScoreConstants.spacingTightMultiplier * averageFaceWidth
        let goodDistance = PitaScoreConstants.spacingGoodMultiplier * averageFaceWidth

        if minimumPairDistance < tightDistance {
            return PitaScoreConstants.spacingTightScore
        }

        if minimumPairDistance >= goodDistance {
            return PitaScoreConstants.spacingMaxScore
        }

        let progress = (minimumPairDistance - tightDistance) / (goodDistance - tightDistance)
        return PitaScoreConstants.spacingTightScore
            + (PitaScoreConstants.spacingMaxScore - PitaScoreConstants.spacingTightScore) * clamp(progress, 0.0, 1.0)
    }

    private func stabilityScore(angularVelocityMagnitude: Double, averageFaceCenterMovement: Double) -> Double {
        if angularVelocityMagnitude > PitaScoreConstants.stabilityAngularZero
            || averageFaceCenterMovement > PitaScoreConstants.stabilityMovementZero {
            return 0
        }

        let angularScore = invertedLinearScore(
            value: angularVelocityMagnitude,
            full: PitaScoreConstants.stabilityAngularFull,
            zero: PitaScoreConstants.stabilityAngularZero
        )
        let movementScore = invertedLinearScore(
            value: averageFaceCenterMovement,
            full: PitaScoreConstants.stabilityMovementFull,
            zero: PitaScoreConstants.stabilityMovementZero
        )
        return PitaScoreConstants.stabilityMaxScore * min(angularScore, movementScore)
    }

    private func brightnessScore(luminance: Double) -> Double {
        if (PitaScoreConstants.brightnessFullMinimum...PitaScoreConstants.brightnessFullMaximum).contains(luminance) {
            return PitaScoreConstants.brightnessMaxScore
        }

        if luminance < PitaScoreConstants.brightnessZeroMinimum || luminance > PitaScoreConstants.brightnessZeroMaximum {
            return 0
        }

        if luminance < PitaScoreConstants.brightnessFullMinimum {
            let progress = (luminance - PitaScoreConstants.brightnessZeroMinimum)
                / (PitaScoreConstants.brightnessFullMinimum - PitaScoreConstants.brightnessZeroMinimum)
            return PitaScoreConstants.brightnessMaxScore * clamp(progress, 0.0, 1.0)
        }

        let progress = (PitaScoreConstants.brightnessZeroMaximum - luminance)
            / (PitaScoreConstants.brightnessZeroMaximum - PitaScoreConstants.brightnessFullMaximum)
        return PitaScoreConstants.brightnessMaxScore * clamp(progress, 0.0, 1.0)
    }

    private func invertedLinearScore(value: Double, full: Double, zero: Double) -> Double {
        if value < full { return 1 }
        if value > zero { return 0 }
        return clamp((zero - value) / (zero - full), 0.0, 1.0)
    }

    private func unionBounds(for faces: [DetectedFace]) -> NormalizedRect? {
        guard let first = faces.first else { return nil }

        let minX = faces.dropFirst().reduce(first.minX) { min($0, $1.minX) }
        let minY = faces.dropFirst().reduce(first.minY) { min($0, $1.minY) }
        let maxX = faces.dropFirst().reduce(first.maxX) { max($0, $1.maxX) }
        let maxY = faces.dropFirst().reduce(first.maxY) { max($0, $1.maxY) }

        return NormalizedRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }

        let sorted = values.sorted()
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[middle - 1] + sorted[middle]) / 2.0
        }
        return sorted[middle]
    }

    private func isInHardDangerZone(face: DetectedFace) -> Bool {
        face.minX < PitaScoreConstants.hardDangerMinX
            || face.maxX > PitaScoreConstants.hardDangerMaxX
            || face.minY < PitaScoreConstants.hardDangerMinY
            || face.maxY > PitaScoreConstants.hardDangerMaxY
    }
}
