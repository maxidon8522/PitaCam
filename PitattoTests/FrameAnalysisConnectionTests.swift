import Foundation
import Testing
@testable import PitaCam

struct FrameAnalysisConnectionTests {
    @Test func autoTargetCountUsesRollingMaximumWithinThreeSeconds() {
        var window = RollingFaceCountWindow(windowDuration: 3.0)
        let start = Date(timeIntervalSince1970: 100)

        #expect(window.record(count: 1, at: start) == 1)
        #expect(window.record(count: 3, at: start.addingTimeInterval(1.0)) == 3)
        #expect(window.record(count: 2, at: start.addingTimeInterval(2.0)) == 3)
        #expect(window.record(count: 1, at: start.addingTimeInterval(5.1)) == 1)
    }

    @Test func cameraViewModelCalculatesScoreAndDirectionWhenScoreDisplayIsDisabled() {
        var settings = AppSettings.default
        settings.showPitaScore = false
        let viewModel = CameraViewModel(settings: settings)

        viewModel.processDetectedFaces([
            testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)
        ], at: Date(timeIntervalSince1970: 100))

        #expect(viewModel.shouldShowPitaScore == false)
        #expect(viewModel.pitaScore != nil)
        #expect(viewModel.frameAnalysis?.pitaScore == viewModel.pitaScore)
    }

    @Test func manualTargetCountOverridesAutoRollingMaximum() {
        let viewModel = CameraViewModel()
        viewModel.targetCountSelection = .manual(4)

        viewModel.processDetectedFaces([
            testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)
        ], at: Date(timeIntervalSince1970: 100))

        #expect(viewModel.expectedFaceCount == 4)
    }

    @Test func visibleManualTargetCountFivePlusUsesFive() {
        let viewModel = CameraViewModel()
        viewModel.targetCountSelection = .manual(5)

        viewModel.processDetectedFaces([
            testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)
        ], at: Date(timeIntervalSince1970: 100))

        #expect(TargetCountSelection.manual(5).displayName == "5+")
        #expect(viewModel.expectedFaceCount == 5)
    }

    @Test func autoTargetCountCanBeSelectedAfterManualTargetCount() {
        let viewModel = CameraViewModel()
        let start = Date(timeIntervalSince1970: 100)
        viewModel.targetCountSelection = .manual(3)
        viewModel.processDetectedFaces([
            testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)
        ], at: start)

        viewModel.targetCountSelection = .auto
        viewModel.processDetectedFaces([
            testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14),
            testFace(id: 2, x: 0.58, y: 0.41, width: 0.14, height: 0.14)
        ], at: start.addingTimeInterval(1.0))

        #expect(viewModel.expectedFaceCount == 2)
    }

    @Test func directionCueUsesInversionSettings() {
        var settings = AppSettings.default
        settings.invertHorizontalGuidance = true
        let viewModel = CameraViewModel(settings: settings)
        viewModel.targetCountSelection = .manual(1)

        viewModel.processDetectedFaces([
            testFace(id: 1, x: 0.10, y: 0.41, width: 0.14, height: 0.14)
        ], at: Date(timeIntervalSince1970: 100))

        #expect(viewModel.directionCue == .left)
    }
}
