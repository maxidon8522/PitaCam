import Foundation

enum DirectionCue: String, Equatable {
    case none
    case left
    case right
    case up
    case down
    case stepBack
    case hold

    func applying(settings: AppSettings) -> DirectionCue {
        var cue = self

        if settings.invertHorizontalGuidance {
            switch cue {
            case .left:
                cue = .right
            case .right:
                cue = .left
            default:
                break
            }
        }

        if settings.invertVerticalGuidance {
            switch cue {
            case .up:
                cue = .down
            case .down:
                cue = .up
            default:
                break
            }
        }

        return cue
    }
}
