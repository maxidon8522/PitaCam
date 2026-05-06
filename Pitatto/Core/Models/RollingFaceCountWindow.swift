import Foundation

struct RollingFaceCountWindow {
    private var samples: [(timestamp: Date, count: Int)] = []
    private let windowDuration: TimeInterval

    init(windowDuration: TimeInterval = 3.0) {
        self.windowDuration = windowDuration
    }

    mutating func record(count: Int, at timestamp: Date) -> Int {
        samples.append((timestamp, max(0, count)))
        prune(at: timestamp)
        return rollingMaximum
    }

    mutating func reset() {
        samples = []
    }

    var rollingMaximum: Int {
        samples.map(\.count).max() ?? 0
    }

    private mutating func prune(at timestamp: Date) {
        samples = samples.filter { timestamp.timeIntervalSince($0.timestamp) <= windowDuration }
    }
}
