import Foundation

enum TargetCountSelection: Hashable, Identifiable {
    case auto
    case manual(Int)

    static let supportedManualCounts = Array(1...5)

    var id: String {
        switch self {
        case .auto:
            "auto"
        case let .manual(count):
            "manual-\(count)"
        }
    }

    var displayName: String {
        switch self {
        case .auto:
            return "Auto"
        case let .manual(count):
            if count >= 5 {
                return "5+"
            }
            return "\(count)"
        }
    }

    var manualCount: Int? {
        guard case let .manual(count) = self else { return nil }
        return clamp(count, 1, 12)
    }

    static func from(settings: AppSettings) -> TargetCountSelection {
        switch settings.defaultTargetCountMode {
        case .auto:
            .auto
        case .manual:
            .manual(clamp(settings.manualTargetCount, 1, 5))
        }
    }
}
