import Foundation

final class ReviewPromptStateStore {
    private enum Key {
        static let successfulCaptureCount = "review.successfulCaptureCount"
        static let activeUsageDates = "review.activeUsageDates"
        static let lastPromptRequestedAt = "review.lastPromptRequestedAt"
        static let firstUseDate = "review.firstUseDate"
        static let lastUseDate = "review.lastUseDate"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> ReviewPromptState {
        ReviewPromptState(
            successfulCaptureCount: defaults.object(forKey: Key.successfulCaptureCount) as? Int ?? 0,
            activeUsageDates: Set(activeUsageDateStrings.compactMap(Self.dateComponents(from:))),
            lastPromptRequestedAt: defaults.object(forKey: Key.lastPromptRequestedAt) as? Date,
            firstUseDate: defaults.object(forKey: Key.firstUseDate) as? Date,
            lastUseDate: defaults.object(forKey: Key.lastUseDate) as? Date
        )
    }

    func save(_ state: ReviewPromptState) {
        defaults.set(state.successfulCaptureCount, forKey: Key.successfulCaptureCount)
        defaults.set(state.activeUsageDates.map(Self.string(from:)).sorted(), forKey: Key.activeUsageDates)
        defaults.set(state.lastPromptRequestedAt, forKey: Key.lastPromptRequestedAt)
        defaults.set(state.firstUseDate, forKey: Key.firstUseDate)
        defaults.set(state.lastUseDate, forKey: Key.lastUseDate)
    }

    private var activeUsageDateStrings: [String] {
        defaults.stringArray(forKey: Key.activeUsageDates) ?? []
    }

    private static func string(from components: DateComponents) -> String {
        [
            components.era ?? 1,
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        ]
        .map(String.init)
        .joined(separator: "-")
    }

    private static func dateComponents(from string: String) -> DateComponents? {
        let values = string.split(separator: "-").compactMap { Int($0) }
        guard values.count == 4 else { return nil }
        return DateComponents(era: values[0], year: values[1], month: values[2], day: values[3])
    }
}
