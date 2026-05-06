import Foundation

struct ReviewPromptState: Equatable {
    var successfulCaptureCount: Int
    var activeUsageDates: Set<DateComponents>
    var lastPromptRequestedAt: Date?
    var firstUseDate: Date?
    var lastUseDate: Date?

    static let empty = ReviewPromptState(
        successfulCaptureCount: 0,
        activeUsageDates: [],
        lastPromptRequestedAt: nil,
        firstUseDate: nil,
        lastUseDate: nil
    )
}
