import Photos
import UIKit

protocol PhotoLibrarySaving {
    func save(_ image: UIImage, completion: @escaping (Result<Void, Error>) -> Void)
}

struct PhotoLibrarySaver: PhotoLibrarySaving {
    enum SaveError: Error {
        case permissionDenied
    }

    func save(_ image: UIImage, completion: @escaping (Result<Void, Error>) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        switch status {
        case .authorized, .limited:
            performSave(image, completion: completion)
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { newStatus in
                guard newStatus == .authorized || newStatus == .limited else {
                    DispatchQueue.main.async {
                        completion(.failure(SaveError.permissionDenied))
                    }
                    return
                }
                performSave(image, completion: completion)
            }
        case .denied, .restricted:
            completion(.failure(SaveError.permissionDenied))
        @unknown default:
            completion(.failure(SaveError.permissionDenied))
        }
    }

    private func performSave(_ image: UIImage, completion: @escaping (Result<Void, Error>) -> Void) {
        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        } completionHandler: { isSuccess, error in
            DispatchQueue.main.async {
                if isSuccess {
                    completion(.success(()))
                } else {
                    completion(.failure(error ?? SaveError.permissionDenied))
                }
            }
        }
    }
}
