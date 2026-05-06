import Foundation
import Testing
@testable import PitaCam

struct ReviewPromptEligibilityTests {
    private let eligibility = ReviewPromptEligibility()
    private var calendar: Calendar {
        Calendar(identifier: .gregorian)
    }

    @Test func fewerThanThreeSuccessfulCapturesIsNotEligible() {
        let state = state(successfulCaptures: 2, usageDays: 2, lastPromptDaysAgo: nil)

        #expect(!eligibility.isEligible(state: state, now: date(day: 10), calendar: calendar))
    }

    @Test func fewerThanTwoUsageDaysIsNotEligible() {
        let state = state(successfulCaptures: 3, usageDays: 1, lastPromptDaysAgo: nil)

        #expect(!eligibility.isEligible(state: state, now: date(day: 10), calendar: calendar))
    }

    @Test func promptWithinThirtyDaysIsNotEligible() {
        let state = state(successfulCaptures: 3, usageDays: 2, lastPromptDaysAgo: 10)

        #expect(!eligibility.isEligible(state: state, now: date(day: 40), calendar: calendar))
    }

    @Test func threeSuccessfulCapturesAcrossTwoDaysAfterCooldownIsEligible() {
        let state = state(successfulCaptures: 3, usageDays: 2, lastPromptDaysAgo: 31)

        #expect(eligibility.isEligible(state: state, now: date(day: 40), calendar: calendar))
    }

    @Test func successfulCaptureThresholdIsEightyFive() {
        #expect(!eligibility.isSuccessfulCapture(score: 84))
        #expect(eligibility.isSuccessfulCapture(score: 85))
    }

    @Test func recordingSaveOrShareCountsSuccessfulCapturesAndUsageDays() {
        var state = ReviewPromptState.empty
        state = eligibility.recordingSaveOrShare(score: 85, at: date(day: 1), in: state, calendar: calendar)
        state = eligibility.recordingSaveOrShare(score: 90, at: date(day: 2), in: state, calendar: calendar)
        state = eligibility.recordingSaveOrShare(score: 70, at: date(day: 2), in: state, calendar: calendar)

        #expect(state.successfulCaptureCount == 2)
        #expect(state.activeUsageDates.count == 2)
    }

    private func state(successfulCaptures: Int, usageDays: Int, lastPromptDaysAgo: Int?) -> ReviewPromptState {
        let now = date(day: 40)
        let promptDate = lastPromptDaysAgo.flatMap { calendar.date(byAdding: .day, value: -$0, to: now) }
        let dates = Set((1...usageDays).map { calendar.dateComponents([.era, .year, .month, .day], from: date(day: $0)) })

        return ReviewPromptState(
            successfulCaptureCount: successfulCaptures,
            activeUsageDates: dates,
            lastPromptRequestedAt: promptDate,
            firstUseDate: date(day: 1),
            lastUseDate: date(day: max(usageDays, 1))
        )
    }

    private func date(day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 4, day: day)) ?? Date(timeIntervalSince1970: 0)
    }
}
