import CoreMedia
import Foundation
import Vision

final class FaceDetectionService {
    typealias Completion = (Result<[DetectedFace], Error>) -> Void

    private let visionQueue = DispatchQueue(label: "com.pitacam.vision.face-detection", qos: .userInitiated)
    private let trackingIDAssigner = FaceTrackingIDAssigner()
    private var isProcessingFrame = false
    private var slowFrameCount = 0
    private var shouldSkipNextFrame = false

    func detectFaces(in sampleBuffer: CMSampleBuffer, completion: @escaping Completion) {
        let timestamp = Date()

        visionQueue.async { [weak self] in
            guard let self, !self.isProcessingFrame else { return }
            if self.shouldSkipNextFrame {
                self.shouldSkipNextFrame = false
                return
            }

            self.isProcessingFrame = true
            defer { self.isProcessingFrame = false }

            let startTime = DispatchTime.now().uptimeNanoseconds
            let request = VNDetectFaceRectanglesRequest()
            let handler = VNImageRequestHandler(
                cmSampleBuffer: sampleBuffer,
                orientation: .right,
                options: [:]
            )

            do {
                try handler.perform([request])
                let observations = request.results ?? []
                let untrackedFaces = observations.map { observation in
                    DetectedFace(
                        id: 0,
                        boundingBox: VisionBoundingBoxConverter.convertToTopLeftNormalized(observation.boundingBox),
                        timestamp: timestamp
                    )
                }
                let faces = self.trackingIDAssigner.assignIDs(to: untrackedFaces)
                self.updateFrameSkippingState(startTime: startTime)
                completion(.success(faces))
            } catch {
                self.updateFrameSkippingState(startTime: startTime)
                completion(.failure(error))
            }
        }
    }

    private func updateFrameSkippingState(startTime: UInt64) {
        let elapsedNanoseconds = DispatchTime.now().uptimeNanoseconds - startTime
        let elapsedMilliseconds = Double(elapsedNanoseconds) / 1_000_000.0

        if elapsedMilliseconds > 100.0 {
            slowFrameCount += 1
        } else if elapsedMilliseconds < 80.0 {
            slowFrameCount = 0
        }

        if slowFrameCount >= 10 {
            shouldSkipNextFrame = true
        }
    }
}
