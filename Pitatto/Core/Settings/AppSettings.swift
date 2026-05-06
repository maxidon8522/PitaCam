import Foundation

struct AppSettings: Equatable {
    enum TargetCountMode: String, Codable, Equatable {
        case auto
        case manual
    }

    var autoCaptureEnabled: Bool
    var soundFeedbackEnabled: Bool
    var hapticFeedbackEnabled: Bool
    var showPitaScore: Bool
    var showPitaCamWatermark: Bool
    var invertHorizontalGuidance: Bool
    var invertVerticalGuidance: Bool
    var defaultTargetCountMode: TargetCountMode
    var manualTargetCount: Int
    var updatedAt: Date

    static let `default` = AppSettings(
        autoCaptureEnabled: true,
        soundFeedbackEnabled: true,
        hapticFeedbackEnabled: true,
        showPitaScore: true,
        showPitaCamWatermark: true,
        invertHorizontalGuidance: false,
        invertVerticalGuidance: false,
        defaultTargetCountMode: .auto,
        manualTargetCount: 1,
        updatedAt: Date(timeIntervalSince1970: 0)
    )
}
