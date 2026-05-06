import Foundation

enum CameraZoomLevel: Double, CaseIterable, Identifiable {
    case x0_5 = 0.5
    case x1 = 1.0
    case x2 = 2.0
    case x3 = 3.0

    var id: Double { rawValue }

    var label: String {
        switch self {
        case .x0_5:
            "0.5x"
        case .x1:
            "1x"
        case .x2:
            "2x"
        case .x3:
            "3x"
        }
    }
}
