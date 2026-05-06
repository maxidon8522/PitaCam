import Foundation
import Testing
import UIKit
@testable import PitaCam

struct ResultPreviewViewModelTests {
    @Test func scoreAndWatermarkVisibilityFollowSettings() {
        let result = captureResult(score: 92)
        let viewModel = ResultPreviewViewModel(
            result: result,
            settings: .default,
            renderer: MockShareImageRenderer(),
            saver: MockPhotoLibrarySaver()
        )

        #expect(viewModel.pitaScoreText == "Pita Score: 92")
        #expect(viewModel.shouldShowWatermark)

        var settings = AppSettings.default
        settings.showPitaScore = false
        settings.showPitaCamWatermark = false
        viewModel.updateSettings(settings)

        #expect(viewModel.pitaScoreText == nil)
        #expect(viewModel.shouldShowWatermark == false)
    }

    @Test func saveUsesPhotoTemplateAndShowsSaved() {
        let renderer = MockShareImageRenderer()
        let saver = MockPhotoLibrarySaver()
        var reviewScores: [Int?] = []
        let viewModel = ResultPreviewViewModel(
            result: captureResult(score: 90),
            settings: .default,
            renderer: renderer,
            saver: saver,
            reviewPromptHandler: { reviewScores.append($0) }
        )

        viewModel.selectedTemplate = .scoreCard
        viewModel.save()

        #expect(renderer.lastTemplate == .photo)
        #expect(saver.saveCallCount == 1)
        #expect(viewModel.statusMessage == "Saved")
        #expect(reviewScores == [90])
    }

    @Test func saveFailureShowsRequiredErrorMessage() {
        let saver = MockPhotoLibrarySaver(saveResult: .failure(MockSaveError.failed))
        let viewModel = ResultPreviewViewModel(
            result: captureResult(score: 90),
            settings: .default,
            renderer: MockShareImageRenderer(),
            saver: saver
        )

        viewModel.save()

        #expect(viewModel.statusMessage == "Could not save photo")
    }

    @Test func shareUsesSelectedTemplateAndCurrentSettings() {
        let renderer = MockShareImageRenderer()
        var reviewScores: [Int?] = []
        let viewModel = ResultPreviewViewModel(
            result: captureResult(score: 88),
            settings: .default,
            renderer: renderer,
            saver: MockPhotoLibrarySaver(),
            reviewPromptHandler: { reviewScores.append($0) }
        )
        var settings = AppSettings.default
        settings.showPitaScore = false
        settings.showPitaCamWatermark = false

        viewModel.selectedTemplate = .scoreCard
        viewModel.updateSettings(settings)
        viewModel.share()

        #expect(renderer.lastTemplate == .scoreCard)
        #expect(renderer.lastSettings?.showPitaScore == false)
        #expect(renderer.lastSettings?.showPitaCamWatermark == false)
        #expect(viewModel.sharePayload != nil)

        viewModel.shareCompleted()

        #expect(reviewScores == [88])
    }

    @Test func captureAspectRatioUsesFourThreeCanvas() {
        let landscapeSize = CaptureAspectRatio.fourThreeCanvasSize(for: CGSize(width: 400, height: 400))
        let portraitSize = CaptureAspectRatio.fourThreeCanvasSize(for: CGSize(width: 300, height: 500))

        #expect(landscapeSize == CGSize(width: 400, height: 300))
        #expect(portraitSize == CGSize(width: 375, height: 500))
    }

    @Test func shareRendererKeepsPhotoTemplateAtFourThreeRatio() {
        let renderer = ShareImageRenderer()
        let renderedImage = renderer.render(
            result: captureResult(image: testImage(size: CGSize(width: 400, height: 400)), score: 90),
            settings: .default,
            template: .photo
        )

        #expect(abs(renderedImage.size.width / renderedImage.size.height - 4.0 / 3.0) < 0.001)
    }

    @Test func scoreCardTemplateKeepsPhotoAreaFourThreeAndAddsCardSpaceOutsidePhoto() {
        let renderer = ShareImageRenderer()
        let renderedImage = renderer.render(
            result: captureResult(image: testImage(size: CGSize(width: 400, height: 300)), score: 90),
            settings: .default,
            template: .scoreCard
        )

        #expect(renderedImage.size.width == 400)
        #expect(renderedImage.size.height > 300)
    }
}

private func captureResult(image: UIImage = UIImage(), score: Int?) -> CaptureResult {
    CaptureResult(
        image: image,
        pitaScore: score,
        detectedFaceCount: 2,
        expectedFaceCount: 3,
        capturedAt: Date(timeIntervalSince1970: 0),
        capturedByAuto: false,
        shouldShowPitaScore: true
    )
}

private func testImage(size: CGSize) -> UIImage {
    UIGraphicsImageRenderer(size: size).image { context in
        UIColor.white.setFill()
        context.fill(CGRect(origin: .zero, size: size))
    }
}

private final class MockShareImageRenderer: ShareImageRendering {
    private(set) var lastTemplate: ShareTemplate?
    private(set) var lastSettings: AppSettings?

    func render(
        result: CaptureResult,
        settings: AppSettings,
        template: ShareTemplate
    ) -> UIImage {
        lastTemplate = template
        lastSettings = settings
        return UIImage()
    }
}

private final class MockPhotoLibrarySaver: PhotoLibrarySaving {
    private(set) var saveCallCount = 0
    private let saveResult: Result<Void, Error>

    init(saveResult: Result<Void, Error> = .success(())) {
        self.saveResult = saveResult
    }

    func save(_ image: UIImage, completion: @escaping (Result<Void, Error>) -> Void) {
        saveCallCount += 1
        completion(saveResult)
    }
}

private enum MockSaveError: Error {
    case failed
}
