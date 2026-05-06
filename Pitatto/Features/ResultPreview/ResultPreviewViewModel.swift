import Combine
import UIKit

struct SharePayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

final class ResultPreviewViewModel: ObservableObject {
    @Published var selectedTemplate: ShareTemplate = .photo
    @Published private(set) var statusMessage: String?
    @Published private(set) var isSaving = false
    @Published var sharePayload: SharePayload?

    private let result: CaptureResult
    private var settings: AppSettings
    private let renderer: ShareImageRendering
    private let saver: PhotoLibrarySaving
    private let reviewPromptHandler: (Int?) -> Void

    var shouldShowPitaScore: Bool {
        settings.showPitaScore && result.pitaScore != nil
    }

    var shouldShowWatermark: Bool {
        settings.showPitaCamWatermark
    }

    var pitaScoreText: String? {
        guard shouldShowPitaScore, let score = result.pitaScore else { return nil }
        return "Pita Score: \(score)"
    }

    var faceCountText: String {
        "\(result.detectedFaceCount)/\(result.expectedFaceCount) faces"
    }

    init(
        result: CaptureResult,
        settings: AppSettings,
        renderer: ShareImageRendering = ShareImageRenderer(),
        saver: PhotoLibrarySaving = PhotoLibrarySaver(),
        reviewPromptHandler: @escaping (Int?) -> Void = { _ in }
    ) {
        self.result = result
        self.settings = settings
        self.renderer = renderer
        self.saver = saver
        self.reviewPromptHandler = reviewPromptHandler
    }

    func updateSettings(_ settings: AppSettings) {
        objectWillChange.send()
        self.settings = settings
    }

    func save() {
        guard !isSaving else { return }
        isSaving = true
        statusMessage = nil
        let image = renderer.render(result: result, settings: settings, template: .photo)
        saver.save(image) { [weak self] saveResult in
            guard let self else { return }
            self.isSaving = false
            switch saveResult {
            case .success:
                self.statusMessage = "Saved"
                self.reviewPromptHandler(self.result.pitaScore)
            case .failure:
                self.statusMessage = "Could not save photo"
            }
        }
    }

    func share() {
        let image = renderer.render(result: result, settings: settings, template: selectedTemplate)
        sharePayload = SharePayload(image: image)
    }

    func shareCompleted() {
        reviewPromptHandler(result.pitaScore)
    }
}
