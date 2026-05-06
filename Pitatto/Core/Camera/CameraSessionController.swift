@preconcurrency import AVFoundation
import CoreMedia
import Foundation
import UIKit

protocol PhotoCapturing: AnyObject {
    func capturePhoto(completion: @escaping (Result<UIImage, CameraError>) -> Void)
}

final class CameraSessionController: NSObject {
    struct ConfigurationResult: Equatable {
        let didUseWideFallback: Bool
        let selectedDeviceType: AVCaptureDevice.DeviceType
        let availableZoomLevels: [CameraZoomLevel]
        let selectedZoomLevel: CameraZoomLevel
        let minDisplayZoomFactor: CGFloat
        let maxDisplayZoomFactor: CGFloat
        let initialDisplayZoomFactor: CGFloat
    }

    let session = AVCaptureSession()
    var videoFrameHandler: ((CMSampleBuffer) -> Void)?

    private let sessionQueue = DispatchQueue(label: "com.pitacam.camera.session", qos: .userInitiated)
    private let videoOutputQueue = DispatchQueue(label: "com.pitacam.camera.video-output", qos: .userInitiated)
    private var isConfigured = false
    private var videoDataOutput: AVCaptureVideoDataOutput?
    private var photoOutput: AVCapturePhotoOutput?
    private var photoCaptureDelegates: [UUID: PhotoCaptureDelegate] = [:]
    private var activeDevice: AVCaptureDevice?
    private var activeZoomLevel: CameraZoomLevel = .x1

    func configureIfNeeded(completion: @escaping (Result<ConfigurationResult, CameraError>) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self else { return }

            if self.isConfigured {
                guard let device = self.activeDevice else {
                    completion(.failure(.configurationFailed))
                    return
                }

                let isUltraWideBase = self.selectedDeviceType == .builtInTripleCamera ||
                                      self.selectedDeviceType == .builtInDualWideCamera ||
                                      self.selectedDeviceType == .builtInUltraWideCamera
                let minDisplayZoom = self.displayZoomFactor(forVideoZoomFactor: device.minAvailableVideoZoomFactor, deviceType: device.deviceType)
                let maxDisplayZoom = self.displayZoomFactor(forVideoZoomFactor: device.activeFormat.videoMaxZoomFactor, deviceType: device.deviceType)

                completion(.success(ConfigurationResult(
                    didUseWideFallback: !isUltraWideBase,
                    selectedDeviceType: self.selectedDeviceType,
                    availableZoomLevels: self.availableZoomLevels(),
                    selectedZoomLevel: self.activeZoomLevel,
                    minDisplayZoomFactor: minDisplayZoom,
                    maxDisplayZoomFactor: maxDisplayZoom,
                    initialDisplayZoomFactor: self.activeZoomLevel.rawValue
                )))
                return
            }

            do {
                let result = try self.configureSession()
                self.isConfigured = true
                completion(.success(result))
            } catch let error as CameraError {
                completion(.failure(error))
            } catch {
                completion(.failure(.configurationFailed))
            }
        }
    }

    func start() {
        sessionQueue.async { [weak self] in
            guard let self, self.isConfigured, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    func capturePhoto(completion: @escaping (Result<UIImage, CameraError>) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self, self.isConfigured, let photoOutput = self.photoOutput else {
                completion(.failure(.configurationFailed))
                return
            }

            let settings = AVCapturePhotoSettings()
            let identifier = UUID()
            let delegate = PhotoCaptureDelegate { [weak self] result in
                DispatchQueue.main.async {
                    completion(result)
                }

                self?.sessionQueue.async {
                    self?.photoCaptureDelegates.removeValue(forKey: identifier)
                }
            }

            self.photoCaptureDelegates[identifier] = delegate
            photoOutput.capturePhoto(with: settings, delegate: delegate)
        }
    }

    func setZoomLevel(_ zoomLevel: CameraZoomLevel, completion: @escaping (CameraZoomLevel) -> Void = { _ in }) {
        sessionQueue.async { [weak self] in
            guard let self, let device = self.activeDevice else {
                completion(.x1)
                return
            }

            let resolvedZoomLevel = self.resolveZoomLevel(zoomLevel, for: device)

            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = self.videoZoomFactor(forDisplayZoomFactor: resolvedZoomLevel.rawValue, deviceType: device.deviceType)
                device.unlockForConfiguration()
                self.activeZoomLevel = resolvedZoomLevel
                completion(resolvedZoomLevel)
            } catch {
                completion(self.activeZoomLevel)
            }
        }
    }

    func setContinuousZoomFactor(_ displayZoomFactor: CGFloat, completion: @escaping (CGFloat) -> Void = { _ in }) {
        sessionQueue.async { [weak self] in
            guard let self, let device = self.activeDevice else {
                completion(1.0)
                return
            }

            let targetVideoZoomFactor = self.videoZoomFactor(forDisplayZoomFactor: displayZoomFactor, deviceType: device.deviceType)
            let minFactor = device.minAvailableVideoZoomFactor
            let maxFactor = device.activeFormat.videoMaxZoomFactor
            let clampedVideoZoomFactor = max(minFactor, min(targetVideoZoomFactor, maxFactor))

            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = clampedVideoZoomFactor
                device.unlockForConfiguration()
                completion(self.displayZoomFactor(forVideoZoomFactor: clampedVideoZoomFactor, deviceType: device.deviceType))
            } catch {
                completion(self.displayZoomFactor(forVideoZoomFactor: device.videoZoomFactor, deviceType: device.deviceType))
            }
        }
    }

    private var selectedDeviceType: AVCaptureDevice.DeviceType {
        guard let input = session.inputs.compactMap({ $0 as? AVCaptureDeviceInput }).first else {
            return .builtInWideAngleCamera
        }
        return input.device.deviceType
    }

    private func configureSession() throws -> ConfigurationResult {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.sessionPreset = .photo

        let cameraSelection = try selectBackCamera()
        let input = try AVCaptureDeviceInput(device: cameraSelection.device)
        guard session.canAddInput(input) else {
            throw CameraError.configurationFailed
        }
        session.addInput(input)
        activeDevice = cameraSelection.device

        let videoOutput = AVCaptureVideoDataOutput()
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: videoOutputQueue)
        guard session.canAddOutput(videoOutput) else {
            throw CameraError.configurationFailed
        }
        session.addOutput(videoOutput)
        videoDataOutput = videoOutput

        let capturePhotoOutput = AVCapturePhotoOutput()
        guard session.canAddOutput(capturePhotoOutput) else {
            throw CameraError.configurationFailed
        }
        session.addOutput(capturePhotoOutput)
        photoOutput = capturePhotoOutput

        activeZoomLevel = cameraSelection.didUseWideFallback ? .x1 : .x0_5
        setInitialZoomLevel(activeZoomLevel, for: cameraSelection.device)

        let minDisplayZoom = displayZoomFactor(forVideoZoomFactor: cameraSelection.device.minAvailableVideoZoomFactor, deviceType: cameraSelection.device.deviceType)
        let maxDisplayZoom = displayZoomFactor(forVideoZoomFactor: cameraSelection.device.activeFormat.videoMaxZoomFactor, deviceType: cameraSelection.device.deviceType)

        return ConfigurationResult(
            didUseWideFallback: cameraSelection.didUseWideFallback,
            selectedDeviceType: cameraSelection.device.deviceType,
            availableZoomLevels: availableZoomLevels(for: cameraSelection.device),
            selectedZoomLevel: activeZoomLevel,
            minDisplayZoomFactor: minDisplayZoom,
            maxDisplayZoomFactor: maxDisplayZoom,
            initialDisplayZoomFactor: activeZoomLevel.rawValue
        )
    }

    private func selectBackCamera() throws -> (device: AVCaptureDevice, didUseWideFallback: Bool) {
        if let device = AVCaptureDevice.default(.builtInTripleCamera, for: .video, position: .back) {
            return (device, false)
        }
        if let device = AVCaptureDevice.default(.builtInDualWideCamera, for: .video, position: .back) {
            return (device, false)
        }
        if let device = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) {
            return (device, false)
        }
        if let device = AVCaptureDevice.default(.builtInDualCamera, for: .video, position: .back) {
            return (device, true)
        }
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
            return (device, true)
        }

        throw CameraError.unavailable
    }

    private func availableZoomLevels() -> [CameraZoomLevel] {
        guard let activeDevice else { return [.x1] }
        return availableZoomLevels(for: activeDevice)
    }

    private func availableZoomLevels(for device: AVCaptureDevice) -> [CameraZoomLevel] {
        let isUltraWideSupported = device.deviceType == .builtInTripleCamera ||
                                   device.deviceType == .builtInDualWideCamera ||
                                   device.deviceType == .builtInUltraWideCamera
        
        return CameraZoomLevel.allCases.filter { level in
            if level == .x0_5 && !isUltraWideSupported { return false }
            let videoFactor = videoZoomFactor(forDisplayZoomFactor: level.rawValue, deviceType: device.deviceType)
            return videoFactor <= device.activeFormat.videoMaxZoomFactor && videoFactor >= device.minAvailableVideoZoomFactor
        }
    }

    private func resolveZoomLevel(_ zoomLevel: CameraZoomLevel, for device: AVCaptureDevice) -> CameraZoomLevel {
        let levels = availableZoomLevels(for: device)
        if levels.contains(zoomLevel) {
            return zoomLevel
        }
        return levels.first ?? .x1
    }

    private func setInitialZoomLevel(_ zoomLevel: CameraZoomLevel, for device: AVCaptureDevice) {
        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = videoZoomFactor(forDisplayZoomFactor: zoomLevel.rawValue, deviceType: device.deviceType)
            device.unlockForConfiguration()
        } catch {
            activeZoomLevel = .x1
        }
    }

    private func displayZoomFactor(forVideoZoomFactor videoZoomFactor: CGFloat, deviceType: AVCaptureDevice.DeviceType) -> CGFloat {
        let isUltraWideBase = deviceType == .builtInTripleCamera ||
                              deviceType == .builtInDualWideCamera ||
                              deviceType == .builtInUltraWideCamera
        return isUltraWideBase ? videoZoomFactor * 0.5 : videoZoomFactor
    }

    private func videoZoomFactor(forDisplayZoomFactor displayZoomFactor: CGFloat, deviceType: AVCaptureDevice.DeviceType) -> CGFloat {
        let isUltraWideBase = deviceType == .builtInTripleCamera ||
                              deviceType == .builtInDualWideCamera ||
                              deviceType == .builtInUltraWideCamera
        return isUltraWideBase ? displayZoomFactor * 2.0 : displayZoomFactor
    }
}

extension CameraSessionController: PhotoCapturing {}

private final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (Result<UIImage, CameraError>) -> Void

    init(completion: @escaping (Result<UIImage, CameraError>) -> Void) {
        self.completion = completion
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        if error != nil {
            completion(.failure(.photoCaptureFailed))
            return
        }

        guard
            let data = photo.fileDataRepresentation(),
            let image = UIImage(data: data)
        else {
            completion(.failure(.photoCaptureFailed))
            return
        }

        completion(.success(image.normalizedToFourThreeCanvas()))
    }
}

extension CameraSessionController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        videoFrameHandler?(sampleBuffer)
    }
}

private extension UIImage {
    func normalizedToFourThreeCanvas() -> UIImage {
        let canvasSize = CaptureAspectRatio.fourThreeCanvasSize(for: size)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true

        return UIGraphicsImageRenderer(size: canvasSize, format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: canvasSize))
            draw(in: aspectFitRect(imageSize: size, canvasSize: canvasSize))
        }
    }

    private func aspectFitRect(imageSize: CGSize, canvasSize: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return CGRect(origin: .zero, size: canvasSize)
        }

        let scale = min(canvasSize.width / imageSize.width, canvasSize.height / imageSize.height)
        let fittedSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return CGRect(
            x: (canvasSize.width - fittedSize.width) / 2,
            y: (canvasSize.height - fittedSize.height) / 2,
            width: fittedSize.width,
            height: fittedSize.height
        )
    }
}
