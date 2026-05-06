import StoreKit
import UIKit

@MainActor
protocol ReviewPromptManaging: AnyObject {
    func recordActiveUsage()
    func handleSaveOrShareCompleted(score: Int?)
    func openAppStoreReviewPage()
}

@MainActor
final class ReviewPromptManager: ReviewPromptManaging {
    private let store: ReviewPromptStateStore
    private let eligibility: ReviewPromptEligibility
    private let calendar: Calendar
    private let now: () -> Date
    private let appStoreAppID: String?
    private let requestReview: () -> Bool
    private let openURL: (URL) -> Void

    init(
        store: ReviewPromptStateStore = ReviewPromptStateStore(),
        eligibility: ReviewPromptEligibility = ReviewPromptEligibility(),
        calendar: Calendar = .current,
        now: @escaping () -> Date = Date.init,
        appStoreAppID: String? = nil,
        requestReview: (() -> Bool)? = nil,
        openURL: @escaping (URL) -> Void = { url in
            UIApplication.shared.open(url)
        }
    ) {
        self.store = store
        self.eligibility = eligibility
        self.calendar = calendar
        self.now = now
        self.appStoreAppID = appStoreAppID
        self.requestReview = requestReview ?? {
            guard let scene = Self.activeWindowScene() else { return false }
            SKStoreReviewController.requestReview(in: scene)
            return true
        }
        self.openURL = openURL
    }

    func recordActiveUsage() {
        let date = now()
        let state = eligibility.recordingUsage(on: date, in: store.load(), calendar: calendar)
        store.save(state)
    }

    func handleSaveOrShareCompleted(score: Int?) {
        let date = now()
        let score = score ?? Int.min
        var state = eligibility.recordingSaveOrShare(score: score, at: date, in: store.load(), calendar: calendar)

        guard eligibility.isSuccessfulCapture(score: score),
              eligibility.isEligible(state: state, now: date, calendar: calendar),
              requestReview() else {
            store.save(state)
            return
        }

        state.lastPromptRequestedAt = date
        store.save(state)
    }

    func openAppStoreReviewPage() {
        guard let appStoreAppID, !appStoreAppID.isEmpty,
              let url = URL(string: "itms-apps://itunes.apple.com/app/id\(appStoreAppID)?action=write-review") else {
            return
        }

        openURL(url)
    }

    private static func activeWindowScene() -> UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
    }
}
