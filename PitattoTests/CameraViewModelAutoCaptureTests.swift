import Foundation
import Testing
import UIKit
@testable import PitaCam

struct CameraViewModelAutoCaptureTests {
    @Test func cameraViewModelTriggersAutoCaptureOnceAndStopsScoreTone() {
        let audio = AutoCaptureMockAudioFeedbackEngine()
        let photoCapturing = MockPhotoCapturing()
        let viewModel = CameraViewModel(
            photoCapturing: photoCapturing,
            feedbackCoordinator: FeedbackCoordinator(
                audioEngine: audio,
                hapticEngine: AutoCaptureMockHapticFeedbackEngine()
            ),
            shutterSoundPlayer: MockShutterSoundPlayer()
        )
        let face = testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)

        viewModel.processDetectedFaces([face], at: Date(timeIntervalSince1970: 100.0))
        viewModel.processDetectedFaces([face], at: Date(timeIntervalSince1970: 100.8))
        viewModel.processDetectedFaces([face], at: Date(timeIntervalSince1970: 101.8))

        #expect(viewModel.autoCaptureTriggerCount == 1)
        #expect(viewModel.autoCaptureState.hasTriggered)
        #expect(viewModel.isResultPreviewActive)
        #expect(viewModel.captureResult?.capturedByAuto == true)
        #expect(photoCapturing.captureCallCount == 1)
        #expect(audio.didStopScoreTone)
    }

    @Test func retakeResetAllowsAutoCaptureAgain() {
        let photoCapturing = MockPhotoCapturing()
        let viewModel = CameraViewModel(
            photoCapturing: photoCapturing,
            feedbackCoordinator: FeedbackCoordinator(
                audioEngine: AutoCaptureMockAudioFeedbackEngine(),
                hapticEngine: AutoCaptureMockHapticFeedbackEngine()
            ),
            shutterSoundPlayer: MockShutterSoundPlayer()
        )
        let face = testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)

        viewModel.processDetectedFaces([face], at: Date(timeIntervalSince1970: 100.0))
        viewModel.processDetectedFaces([face], at: Date(timeIntervalSince1970: 100.8))

        #expect(viewModel.autoCaptureState.hasTriggered)

        viewModel.resetAutoCaptureForRetake()

        #expect(viewModel.autoCaptureTriggerCount == 0)
        #expect(viewModel.autoCaptureState == .idle)
        #expect(viewModel.isResultPreviewActive == false)
        #expect(viewModel.captureResult == nil)

        viewModel.processDetectedFaces([face], at: Date(timeIntervalSince1970: 101.0))
        viewModel.processDetectedFaces([face], at: Date(timeIntervalSince1970: 101.8))

        #expect(viewModel.autoCaptureTriggerCount == 1)
        #expect(viewModel.autoCaptureState.hasTriggered)
        #expect(photoCapturing.captureCallCount == 2)
    }

    @Test func manualCaptureWorksWithoutFrameAnalysisAndStopsScoreTone() {
        let audio = AutoCaptureMockAudioFeedbackEngine()
        let shutterSound = MockShutterSoundPlayer()
        let photoCapturing = MockPhotoCapturing()
        let viewModel = CameraViewModel(
            photoCapturing: photoCapturing,
            feedbackCoordinator: FeedbackCoordinator(
                audioEngine: audio,
                hapticEngine: AutoCaptureMockHapticFeedbackEngine()
            ),
            shutterSoundPlayer: shutterSound
        )

        viewModel.captureManually()

        #expect(photoCapturing.captureCallCount == 1)
        #expect(audio.didStopScoreTone)
        #expect(shutterSound.playCallCount == 1)
        #expect(viewModel.captureResult?.capturedByAuto == false)
        #expect(viewModel.captureResult?.pitaScore == nil)
    }
}

private final class AutoCaptureMockAudioFeedbackEngine: AudioFeedbackEngineProtocol {
    var didStopScoreTone = false

    func updateScoreTone(score: Int) {}

    func playDirectionCue(_ cue: DirectionCue) {}

    func playReadyCue() {}

    func stopScoreTone() {
        didStopScoreTone = true
    }

    func stopAll() {}
}

private final class AutoCaptureMockHapticFeedbackEngine: HapticFeedbackEngineProtocol {
    func play(_ pattern: HapticFeedbackPattern) {}

    func stopAll() {}
}

private final class MockPhotoCapturing: PhotoCapturing {
    var captureCallCount = 0

    func capturePhoto(completion: @escaping (Result<UIImage, CameraError>) -> Void) {
        captureCallCount += 1
        completion(.success(UIImage()))
    }
}

private final class MockShutterSoundPlayer: ShutterSoundPlaying {
    var playCallCount = 0

    func play() {
        playCallCount += 1
    }
}
