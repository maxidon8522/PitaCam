import Foundation

enum CameraError: Error, Equatable, LocalizedError {
    case unavailable
    case configurationFailed
    case permissionDenied
    case faceDetectionUnavailable
    case photoCaptureFailed

    var errorDescription: String? {
        switch self {
        case .unavailable:
            "Camera is unavailable on this device."
        case .configurationFailed:
            "Camera could not be configured."
        case .permissionDenied:
            "Camera access is required."
        case .faceDetectionUnavailable:
            "Face guidance is unavailable. Manual capture is still available."
        case .photoCaptureFailed:
            "Photo could not be captured."
        }
    }
}
