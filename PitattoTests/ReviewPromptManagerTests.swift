import Foundation
import Testing
@testable import PitaCam

@MainActor
struct ReviewPromptManagerTests {
    private var calendar: Calendar {
        Calendar(identifier: .gregorian)
    }

    @Test func activeUsageIsPersisted() throws {
        let defaults = try #require(UserDefaults(suiteName: "ReviewPromptManagerTests.activeUsage"))
        defaults.removePersistentDomain(forName: "ReviewPromptManagerTests.activeUsage")
        let store = ReviewPromptStateStore(defaults: defaults)
        let manager = ReviewPromptManager(
            store: store,
            calendar: calendar,
            now: { date(day: 1) },
            requestReview: { false }
        )

        manager.recordActiveUsage()

        let state = store.load()
        #expect(state.activeUsageDates.count == 1)
        #expect(state.firstUseDate == date(day: 1))
        #expect(state.lastUseDate == date(day: 1))
    }

    @Test func eligibleSuccessfulSaveOrShareRequestsReviewAndRecordsPromptDate() throws {
        let defaults = try #require(UserDefaults(suiteName: "ReviewPromptManagerTests.eligible"))
        defaults.removePersistentDomain(forName: "ReviewPromptManagerTests.eligible")
        let store = ReviewPromptStateStore(defaults: defaults)
        var currentDate = date(day: 1)
        var requestCount = 0
        let manager = ReviewPromptManager(
            store: store,
            calendar: calendar,
            now: { currentDate },
            requestReview: {
                requestCount += 1
                return true
            }
        )

        manager.recordActiveUsage()
        currentDate = date(day: 2)
        manager.handleSaveOrShareCompleted(score: 85)
        manager.handleSaveOrShareCompleted(score: 90)
        manager.handleSaveOrShareCompleted(score: 95)

        let state = store.load()
        #expect(requestCount == 1)
        #expect(state.successfulCaptureCount == 3)
        #expect(state.activeUsageDates.count == 2)
        #expect(state.lastPromptRequestedAt == date(day: 2))
    }

    @Test func unsuccessfulSaveOrShareDoesNotRequestReview() throws {
        let defaults = try #require(UserDefaults(suiteName: "ReviewPromptManagerTests.unsuccessful"))
        defaults.removePersistentDomain(forName: "ReviewPromptManagerTests.unsuccessful")
        let store = ReviewPromptStateStore(defaults: defaults)
        var requestCount = 0
        let manager = ReviewPromptManager(
            store: store,
            calendar: calendar,
            now: { date(day: 2) },
            requestReview: {
                requestCount += 1
                return true
            }
        )

        manager.handleSaveOrShareCompleted(score: 84)

        #expect(requestCount == 0)
        #expect(store.load().successfulCaptureCount == 0)
    }

    @Test func cooldownPreventsRepeatedPromptWithinThirtyDays() throws {
        let defaults = try #require(UserDefaults(suiteName: "ReviewPromptManagerTests.cooldown"))
        defaults.removePersistentDomain(forName: "ReviewPromptManagerTests.cooldown")
        let store = ReviewPromptStateStore(defaults: defaults)
        store.save(ReviewPromptState(
            successfulCaptureCount: 3,
            activeUsageDates: [
                calendar.dateComponents([.era, .year, .month, .day], from: date(day: 1)),
                calendar.dateComponents([.era, .year, .month, .day], from: date(day: 2))
            ],
            lastPromptRequestedAt: date(day: 2),
            firstUseDate: date(day: 1),
            lastUseDate: date(day: 2)
        ))
        var requestCount = 0
        let manager = ReviewPromptManager(
            store: store,
            calendar: calendar,
            now: { date(day: 20) },
            requestReview: {
                requestCount += 1
                return true
            }
        )

        manager.handleSaveOrShareCompleted(score: 99)

        #expect(requestCount == 0)
        #expect(store.load().successfulCaptureCount == 4)
        #expect(store.load().lastPromptRequestedAt == date(day: 2))
    }

    @Test func ratePitaCamOpensReviewURLOnlyWhenAppIDIsConfigured() {
        var openedURLs: [URL] = []
        let configuredManager = ReviewPromptManager(
            appStoreAppID: "1234567890",
            requestReview: { false },
            openURL: { openedURLs.append($0) }
        )
        let unconfiguredManager = ReviewPromptManager(
            appStoreAppID: nil,
            requestReview: { false },
            openURL: { openedURLs.append($0) }
        )

        configuredManager.openAppStoreReviewPage()
        unconfiguredManager.openAppStoreReviewPage()

        #expect(openedURLs.count == 1)
        #expect(openedURLs.first?.absoluteString == "itms-apps://itunes.apple.com/app/id1234567890?action=write-review")
    }

    private func date(day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 4, day: day)) ?? Date(timeIntervalSince1970: 0)
    }
}
