import Foundation

struct ReviewPromptEligibility {
    static let successfulCaptureScoreThreshold = 85
    static let requiredSuccessfulCaptureCount = 3
    static let requiredActiveUsageDays = 2
    static let promptCooldownDays = 30

    func isEligible(state: ReviewPromptState, now: Date, calendar: Calendar = .current) -> Bool {
        guard state.successfulCaptureCount >= Self.requiredSuccessfulCaptureCount else {
            return false
        }

        guard state.activeUsageDates.count >= Self.requiredActiveUsageDays else {
            return false
        }

        if let lastPromptRequestedAt = state.lastPromptRequestedAt,
           let cooldownEnd = calendar.date(byAdding: .day, value: Self.promptCooldownDays, to: lastPromptRequestedAt),
           now < cooldownEnd {
            return false
        }

        return true
    }

    func isSuccessfulCapture(score: Int) -> Bool {
        score >= Self.successfulCaptureScoreThreshold
    }

    func recordingUsage(on date: Date, in state: ReviewPromptState, calendar: Calendar = .current) -> ReviewPromptState {
        var next = state
        next.activeUsageDates.insert(calendar.dateComponents([.era, .year, .month, .day], from: date))
        next.firstUseDate = next.firstUseDate ?? date
        next.lastUseDate = date
        return next
    }

    func recordingSaveOrShare(score: Int, at date: Date, in state: ReviewPromptState, calendar: Calendar = .current) -> ReviewPromptState {
        var next = recordingUsage(on: date, in: state, calendar: calendar)
        if isSuccessfulCapture(score: score) {
            next.successfulCaptureCount += 1
        }
        return next
    }
}
