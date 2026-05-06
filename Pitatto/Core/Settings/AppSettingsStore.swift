import Foundation

final class AppSettingsStore {
    private enum Key {
        static let autoCaptureEnabled = "settings.autoCaptureEnabled"
        static let soundFeedbackEnabled = "settings.soundFeedbackEnabled"
        static let hapticFeedbackEnabled = "settings.hapticFeedbackEnabled"
        static let showPitaScore = "settings.showPitaScore"
        static let showPitaCamWatermark = "settings.showPitaCamWatermark"
        static let invertHorizontalGuidance = "settings.invertHorizontalGuidance"
        static let invertVerticalGuidance = "settings.invertVerticalGuidance"
        static let defaultTargetCountMode = "settings.defaultTargetCountMode"
        static let manualTargetCount = "settings.manualTargetCount"
        static let updatedAt = "settings.updatedAt"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> AppSettings {
        let fallback = AppSettings.default
        let modeRaw = defaults.string(forKey: Key.defaultTargetCountMode) ?? fallback.defaultTargetCountMode.rawValue

        return AppSettings(
            autoCaptureEnabled: bool(forKey: Key.autoCaptureEnabled, default: fallback.autoCaptureEnabled),
            soundFeedbackEnabled: bool(forKey: Key.soundFeedbackEnabled, default: fallback.soundFeedbackEnabled),
            hapticFeedbackEnabled: bool(forKey: Key.hapticFeedbackEnabled, default: fallback.hapticFeedbackEnabled),
            showPitaScore: bool(forKey: Key.showPitaScore, default: fallback.showPitaScore),
            showPitaCamWatermark: bool(forKey: Key.showPitaCamWatermark, default: fallback.showPitaCamWatermark),
            invertHorizontalGuidance: bool(forKey: Key.invertHorizontalGuidance, default: fallback.invertHorizontalGuidance),
            invertVerticalGuidance: bool(forKey: Key.invertVerticalGuidance, default: fallback.invertVerticalGuidance),
            defaultTargetCountMode: AppSettings.TargetCountMode(rawValue: modeRaw) ?? fallback.defaultTargetCountMode,
            manualTargetCount: clamp(defaults.object(forKey: Key.manualTargetCount) as? Int ?? fallback.manualTargetCount, 1, 12),
            updatedAt: defaults.object(forKey: Key.updatedAt) as? Date ?? fallback.updatedAt
        )
    }

    func save(_ settings: AppSettings) {
        defaults.set(settings.autoCaptureEnabled, forKey: Key.autoCaptureEnabled)
        defaults.set(settings.soundFeedbackEnabled, forKey: Key.soundFeedbackEnabled)
        defaults.set(settings.hapticFeedbackEnabled, forKey: Key.hapticFeedbackEnabled)
        defaults.set(settings.showPitaScore, forKey: Key.showPitaScore)
        defaults.set(settings.showPitaCamWatermark, forKey: Key.showPitaCamWatermark)
        defaults.set(settings.invertHorizontalGuidance, forKey: Key.invertHorizontalGuidance)
        defaults.set(settings.invertVerticalGuidance, forKey: Key.invertVerticalGuidance)
        defaults.set(settings.defaultTargetCountMode.rawValue, forKey: Key.defaultTargetCountMode)
        defaults.set(clamp(settings.manualTargetCount, 1, 12), forKey: Key.manualTargetCount)
        defaults.set(settings.updatedAt, forKey: Key.updatedAt)
    }

    private func bool(forKey key: String, default defaultValue: Bool) -> Bool {
        defaults.object(forKey: key) as? Bool ?? defaultValue
    }
}
