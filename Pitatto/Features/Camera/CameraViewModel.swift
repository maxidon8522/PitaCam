import AVFoundation
import Combine
import CoreMedia
import UIKit

final class CameraViewModel: ObservableObject {
    @Published private(set) var permissionState: CameraPermissionState
    @Published private(set) var error: CameraError?
    @Published private(set) var fallbackNotice: String?
    @Published private(set) var detectedFaces: [DetectedFace] = []
    @Published private(set) var frameAnalysis: FrameAnalysis?
    @Published private(set) var autoCaptureState: AutoCaptureState = .idle
    @Published private(set) var autoCaptureTriggerCount = 0
    @Published private(set) var isResultPreviewActive = false
    @Published private(set) var captureResult: CaptureResult?
    @Published private(set) var isCapturingPhoto = false
    @Published private(set) var settings: AppSettings
    @Published private(set) var availableZoomLevels: [CameraZoomLevel] = CameraZoomLevel.allCases
    @Published private(set) var selectedZoomLevel: CameraZoomLevel = .x0_5
    @Published private(set) var minZoomFactor: CGFloat = 0.5
    @Published private(set) var maxZoomFactor: CGFloat = 3.0
    @Published private(set) var currentZoomFactor: CGFloat = 0.5
    @Published var targetCountSelection: TargetCountSelection {
        didSet {
            guard oldValue != targetCountSelection else { return }
            rollingFaceCountWindow.reset()
            updateAnalysis(with: detectedFaces, at: Date())
        }
    }

    let sessionController: CameraSessionController
    private let faceDetectionService: FaceDetectionService
    private let pitaScoreCalculator: PitaScoreCalculator
    private let directionCueCalculator: DirectionCueCalculator
    private let feedbackCoordinator: FeedbackCoordinator
    private let hapticDirectionGuide: HapticDirectionGuide
    private let photoCapturing: PhotoCapturing
    private let shutterSoundPlayer: ShutterSoundPlaying
    private var autoCaptureEvaluator: AutoCaptureEvaluator
    private var rollingFaceCountWindow = RollingFaceCountWindow()
    private var previousFaces: [DetectedFace] = []

    var detectedFaceCount: Int {
        detectedFaces.count
    }

    var expectedFaceCount: Int {
        frameAnalysis?.expectedFaceCount ?? 1
    }

    var pitaScore: Int? {
        frameAnalysis?.pitaScore
    }

    var directionCue: DirectionCue {
        frameAnalysis?.directionCue ?? .stepBack
    }

    var shouldShowPitaScore: Bool {
        settings.showPitaScore
    }

    init(
        sessionController: CameraSessionController = CameraSessionController(),
        photoCapturing: PhotoCapturing? = nil,
        faceDetectionService: FaceDetectionService = FaceDetectionService(),
        pitaScoreCalculator: PitaScoreCalculator = PitaScoreCalculator(),
        directionCueCalculator: DirectionCueCalculator = DirectionCueCalculator(),
        feedbackCoordinator: FeedbackCoordinator = FeedbackCoordinator(),
        hapticDirectionGuide: HapticDirectionGuide = HapticDirectionGuide(),
        autoCaptureEvaluator: AutoCaptureEvaluator = AutoCaptureEvaluator(),
        shutterSoundPlayer: ShutterSoundPlaying = ShutterSoundPlayer(),
        settings: AppSettings = .default
    ) {
        self.sessionController = sessionController
        self.faceDetectionService = faceDetectionService
        self.pitaScoreCalculator = pitaScoreCalculator
        self.directionCueCalculator = directionCueCalculator
        self.feedbackCoordinator = feedbackCoordinator
        self.hapticDirectionGuide = hapticDirectionGuide
        self.photoCapturing = photoCapturing ?? sessionController
        self.shutterSoundPlayer = shutterSoundPlayer
        self.autoCaptureEvaluator = autoCaptureEvaluator
        self.settings = settings
        self.targetCountSelection = TargetCountSelection.from(settings: settings)
        self.permissionState = CameraPermissionState(status: AVCaptureDevice.authorizationStatus(for: .video))
        self.sessionController.videoFrameHandler = { [weak self] sampleBuffer in
            self?.analyzeFrame(sampleBuffer)
        }
    }

    func refreshPermissionState() {
        permissionState = CameraPermissionState(status: AVCaptureDevice.authorizationStatus(for: .video))
    }

    func requestCameraAccess() {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] isGranted in
            DispatchQueue.main.async {
                guard let self else { return }
                self.permissionState = isGranted ? .authorized : .denied
                if isGranted {
                    self.configureAndStartSession()
                }
            }
        }
    }

    func configureAndStartSession() {
        guard permissionState == .authorized else {
            error = .permissionDenied
            return
        }

        sessionController.configureIfNeeded { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }

                switch result {
                case let .success(configuration):
                    self.error = nil
                    self.fallbackNotice = configuration.didUseWideFallback
                        ? "0.5x camera is not available on this device."
                        : nil
                    self.availableZoomLevels = configuration.availableZoomLevels
                    self.selectedZoomLevel = configuration.selectedZoomLevel
                    self.minZoomFactor = configuration.minDisplayZoomFactor
                    self.maxZoomFactor = configuration.maxDisplayZoomFactor
                    self.currentZoomFactor = configuration.initialDisplayZoomFactor
                    self.sessionController.start()
                case let .failure(error):
                    self.error = error
                }
            }
        }
    }

    func stopSession() {
        sessionController.stop()
        feedbackCoordinator.stopAll()
        hapticDirectionGuide.guide(direction: .none, intensity: 0)
        detectedFaces = []
        frameAnalysis = nil
        captureResult = nil
        isCapturingPhoto = false
        if !autoCaptureState.hasTriggered {
            autoCaptureEvaluator.resetForRetake()
            autoCaptureState = autoCaptureEvaluator.state
            autoCaptureTriggerCount = 0
            isResultPreviewActive = false
        }
        previousFaces = []
        rollingFaceCountWindow.reset()
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    func updateSettings(_ settings: AppSettings) {
        self.settings = settings
        if !settings.soundFeedbackEnabled {
            feedbackCoordinator.stopForCaptureStart()
        }
        if !settings.hapticFeedbackEnabled {
            hapticDirectionGuide.guide(direction: .none, intensity: 0)
        }
        if frameAnalysis != nil {
            processDetectedFaces(detectedFaces, at: Date())
        }
    }

    func stopFeedbackForCaptureStart() {
        feedbackCoordinator.stopForCaptureStart()
    }

    func captureManually() {
        startPhotoCapture(capturedByAuto: false)
    }

    func setZoomLevel(_ zoomLevel: CameraZoomLevel) {
        guard availableZoomLevels.contains(zoomLevel) else { return }

        sessionController.setZoomLevel(zoomLevel) { [weak self] resolvedZoomLevel in
            DispatchQueue.main.async {
                self?.selectedZoomLevel = resolvedZoomLevel
                self?.currentZoomFactor = resolvedZoomLevel.rawValue
            }
        }
    }

    func setContinuousZoomFactor(_ factor: CGFloat) {
        sessionController.setContinuousZoomFactor(factor) { [weak self] actualFactor in
            DispatchQueue.main.async {
                self?.currentZoomFactor = actualFactor
                
                // Optional: Update selectedZoomLevel if it exactly matches a preset
                if let matchedLevel = CameraZoomLevel.allCases.first(where: { abs($0.rawValue - actualFactor) < 0.01 }) {
                    self?.selectedZoomLevel = matchedLevel
                }
            }
        }
    }

    func resetAutoCaptureForRetake() {
        captureResult = nil
        isCapturingPhoto = false
        autoCaptureEvaluator.resetForRetake()
        autoCaptureState = autoCaptureEvaluator.state
        autoCaptureTriggerCount = 0
        isResultPreviewActive = false

        if permissionState == .authorized {
            configureAndStartSession()
        }
    }

    func processDetectedFaces(_ faces: [DetectedFace], at timestamp: Date = Date()) {
        detectedFaces = faces
        updateAnalysis(with: faces, at: timestamp)
    }

    private func analyzeFrame(_ sampleBuffer: CMSampleBuffer) {
        faceDetectionService.detectFaces(in: sampleBuffer) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }

                switch result {
                case let .success(faces):
                    self.processDetectedFaces(faces)
                    if self.error == .faceDetectionUnavailable {
                        self.error = nil
                    }
                case .failure:
                    self.processDetectedFaces([])
                    self.error = .faceDetectionUnavailable
                }
            }
        }
    }

    private func updateAnalysis(with faces: [DetectedFace], at timestamp: Date) {
        let expectedFaceCount = expectedFaceCount(for: faces, at: timestamp)
        let averageMovement = averageFaceCenterMovement(from: previousFaces, to: faces)
        let scoreComponents = pitaScoreCalculator.calculate(
            faces: faces,
            expectedFaceCount: expectedFaceCount,
            brightness: 0.50,
            angularVelocityMagnitude: 0.0,
            averageFaceCenterMovement: averageMovement
        )
        let cue = directionCueCalculator.calculateCue(
            faces: faces,
            expectedFaceCount: expectedFaceCount,
            score: scoreComponents.totalScore,
            timestamp: timestamp.timeIntervalSinceReferenceDate,
            settings: settings,
            isAutoCaptureStabilizing: autoCaptureEvaluator.isStabilizing
        )

        let analysis = FrameAnalysis(
            faces: faces,
            detectedFaceCount: faces.count,
            expectedFaceCount: expectedFaceCount,
            pitaScoreComponents: scoreComponents,
            directionCue: cue,
            timestamp: timestamp
        )
        frameAnalysis = analysis
        if !isResultPreviewActive && !isCapturingPhoto {
            feedbackCoordinator.update(analysis: analysis, settings: settings, now: timestamp)
            updateHapticDirectionGuide(with: scoreComponents)
        }
        let autoCaptureEvaluation = autoCaptureEvaluator.evaluate(
            analysis: analysis,
            settings: settings,
            isResultPreviewActive: isResultPreviewActive
        )
        autoCaptureState = autoCaptureEvaluator.state
        if autoCaptureEvaluation == .trigger {
            autoCaptureTriggerCount += 1
            isResultPreviewActive = true
            startPhotoCapture(capturedByAuto: true)
        }
        previousFaces = faces
    }

    private func startPhotoCapture(capturedByAuto: Bool) {
        guard !isCapturingPhoto else { return }

        let analysis = frameAnalysis
        isCapturingPhoto = true
        isResultPreviewActive = true
        stopFeedbackForCaptureStart()
        hapticDirectionGuide.guide(direction: .none, intensity: 0)
        shutterSoundPlayer.play()

        photoCapturing.capturePhoto { [weak self] result in
            guard let self else { return }
            self.isCapturingPhoto = false

            switch result {
            case let .success(image):
                self.sessionController.stop()
                self.error = nil
                self.captureResult = CaptureResult(
                    image: image,
                    pitaScore: analysis?.pitaScore,
                    detectedFaceCount: analysis?.detectedFaceCount ?? self.detectedFaceCount,
                    expectedFaceCount: analysis?.expectedFaceCount ?? self.expectedFaceCount,
                    capturedAt: Date(),
                    capturedByAuto: capturedByAuto,
                    shouldShowPitaScore: self.settings.showPitaScore
                )
            case let .failure(error):
                self.error = error
                self.isResultPreviewActive = self.captureResult != nil
            }
        }
    }

    private func expectedFaceCount(for faces: [DetectedFace], at timestamp: Date) -> Int {
        switch targetCountSelection {
        case .auto:
            let rollingMaximum = rollingFaceCountWindow.record(count: faces.count, at: timestamp)
            return max(1, rollingMaximum)
        case let .manual(count):
            return clamp(count, 1, 12)
        }
    }

    private func averageFaceCenterMovement(from previousFaces: [DetectedFace], to currentFaces: [DetectedFace]) -> Double {
        guard !previousFaces.isEmpty, !currentFaces.isEmpty else { return 0.0 }

        let previousByID = Dictionary(uniqueKeysWithValues: previousFaces.map { ($0.id, $0) })
        let distances = currentFaces.compactMap { face -> Double? in
            guard let previousFace = previousByID[face.id] else { return nil }
            let xDistance = face.centerX - previousFace.centerX
            let yDistance = face.centerY - previousFace.centerY
            return sqrt(xDistance * xDistance + yDistance * yDistance)
        }

        guard !distances.isEmpty else { return 0.0 }
        return distances.reduce(0.0, +) / Double(distances.count)
    }

    private func updateHapticDirectionGuide(with components: PitaScoreComponents) {
        guard settings.hapticFeedbackEnabled else {
            hapticDirectionGuide.guide(direction: .none, intensity: 0)
            return
        }

        let decision = HapticDirectionGuideResolver.resolve(
            groupCenterX: components.groupCenterX,
            groupCenterY: components.groupCenterY
        )
        hapticDirectionGuide.guide(direction: decision.direction, intensity: decision.intensity)
    }
}
