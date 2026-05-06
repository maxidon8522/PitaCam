import CoreHaptics
import Foundation
import QuartzCore
import UIKit

enum PitaHapticDirection: Equatable {
    case up
    case down
    case left
    case right
    case none
}

struct HapticDirectionGuideDecision: Equatable {
    var direction: PitaHapticDirection
    var intensity: Float
}

enum HapticDirectionGuideResolver {
    static func resolve(
        groupCenterX: Double?,
        groupCenterY: Double?,
        targetX: Double = PitaScoreConstants.idealCenterX,
        targetY: Double = PitaScoreConstants.idealCenterY,
        deadZoneX: Double = 0.06,
        deadZoneY: Double = 0.06
    ) -> HapticDirectionGuideDecision {
        guard let groupCenterX, let groupCenterY else {
            return HapticDirectionGuideDecision(direction: .none, intensity: 0)
        }

        let dx = groupCenterX - targetX
        let dy = groupCenterY - targetY

        if abs(dx) < deadZoneX && abs(dy) < deadZoneY {
            return HapticDirectionGuideDecision(direction: .none, intensity: 0)
        }

        if abs(dx) > abs(dy) {
            let intensity = Float(min(abs(dx) / 0.35, 1.0))
            return HapticDirectionGuideDecision(direction: dx < 0 ? .right : .left, intensity: intensity)
        }

        let intensity = Float(min(abs(dy) / 0.35, 1.0))
        return HapticDirectionGuideDecision(direction: dy < 0 ? .down : .up, intensity: intensity)
    }
}

final class HapticDirectionGuide {
    private var engine: CHHapticEngine?
    private var lastPlayedAt: CFTimeInterval = 0
    private var lastDirection: PitaHapticDirection = .none

    init() {
        prepare()
    }

    func prepare() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }

        do {
            engine = try CHHapticEngine()
            engine?.stoppedHandler = { [weak self] _ in
                self?.engine = nil
            }
            engine?.resetHandler = { [weak self] in
                self?.prepare()
            }
            try engine?.start()
        } catch {
            engine = nil
        }
    }

    func guide(direction: PitaHapticDirection, intensity: Float) {
        guard direction != .none else {
            lastDirection = .none
            return
        }

        let now = CACurrentMediaTime()
        let minInterval: CFTimeInterval = direction == lastDirection ? 0.22 : 0.12
        guard now - lastPlayedAt > minInterval else { return }

        lastPlayedAt = now
        lastDirection = direction

        let clampedIntensity = max(0.15, min(intensity, 1.0))

        do {
            if engine == nil {
                prepare()
            }
            let pattern = try makeSwipePattern(direction: direction, intensity: clampedIntensity)
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: 0)
        } catch {
            UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: CGFloat(clampedIntensity))
        }
    }

    private func makeSwipePattern(direction: PitaHapticDirection, intensity: Float) throws -> CHHapticPattern {
        let sharpness: Float

        switch direction {
        case .up:
            sharpness = 0.75
        case .down:
            sharpness = 0.25
        case .left, .right:
            sharpness = 0.50
        case .none:
            sharpness = 0.50
        }

        let values: [Float]

        switch direction {
        case .right, .down:
            values = [0.20, 0.45, 0.85, 0.45]
        case .left, .up:
            values = [0.85, 0.45, 0.20, 0.45]
        case .none:
            values = []
        }

        let events = values.enumerated().map { index, value in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: value * intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                ],
                relativeTime: Double(index) * 0.045
            )
        }

        return try CHHapticPattern(events: events, parameters: [])
    }
}
