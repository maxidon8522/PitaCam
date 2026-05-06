import Foundation

enum AutoCaptureState: Equatable {
    case idle
    case stabilizing(startedAt: Date)
    case triggered(triggeredAt: Date)

    var isStabilizing: Bool {
        if case .stabilizing = self {
            return true
        }
        return false
    }

    var hasTriggered: Bool {
        if case .triggered = self {
            return true
        }
        return false
    }
}
