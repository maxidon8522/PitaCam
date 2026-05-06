import Foundation

struct AudioTone: Equatable {
    var frequency: Double
    var duration: TimeInterval
    var volume: Double = 0.10
}

enum FeedbackPatterns {
    static let readyCueThreshold = 88

    static func scoreFrequency(for score: Int) -> Double {
        220.0 + (Double(clamp(score, 0, 100)) / 100.0) * 660.0
    }

    static func scoreVolume(for score: Int) -> Double {
        let normalizedScore = Double(clamp(score, 0, 100)) / 100.0
        return 0.03 + normalizedScore * 0.09
    }

    static func scorePulseInterval(for score: Int) -> TimeInterval? {
        switch clamp(score, 0, 100) {
        case 0..<40:
            1.400
        case 40..<70:
            0.950
        case 70..<readyCueThreshold:
            0.650
        default:
            nil
        }
    }

    static func readyCuePattern() -> (tones: [AudioTone], interval: TimeInterval) {
        (
            [
                AudioTone(frequency: 500, duration: 0.070, volume: 0.13),
                AudioTone(frequency: 620, duration: 0.080, volume: 0.12)
            ],
            0.100
        )
    }

    static func soundPattern(for cue: DirectionCue) -> (tones: [AudioTone], interval: TimeInterval)? {
        switch cue {
        case .none:
            nil
        case .left:
            ([AudioTone(frequency: 300, duration: 0.055, volume: 0.07)], 0.120)
        case .right:
            ([AudioTone(frequency: 460, duration: 0.050, volume: 0.07)], 0.120)
        case .up:
            ([AudioTone(frequency: 420, duration: 0.055, volume: 0.07)], 0.120)
        case .down:
            ([AudioTone(frequency: 360, duration: 0.060, volume: 0.07)], 0.120)
        case .stepBack:
            ([AudioTone(frequency: 240, duration: 0.075, volume: 0.08)], 0.120)
        case .hold:
            nil
        }
    }

    static func hapticPattern(for cue: DirectionCue, intensity: Double) -> HapticFeedbackPattern? {
        let clampedIntensity = clamp(intensity, 0.25, 0.85)

        switch cue {
        case .none:
            return nil
        case .left:
            return HapticFeedbackPattern(events: [
                HapticFeedbackEvent(time: 0.000, intensity: clampedIntensity * 0.75, sharpness: 0.25, duration: 0.120),
                HapticFeedbackEvent(time: 0.220, intensity: clampedIntensity * 0.75, sharpness: 0.25, duration: 0.120)
            ])
        case .right:
            return HapticFeedbackPattern(events: [
                HapticFeedbackEvent(time: 0.000, intensity: clampedIntensity, sharpness: 0.85, duration: 0.040),
                HapticFeedbackEvent(time: 0.080, intensity: clampedIntensity, sharpness: 0.85, duration: 0.040),
                HapticFeedbackEvent(time: 0.160, intensity: clampedIntensity, sharpness: 0.85, duration: 0.040)
            ])
        case .up:
            return HapticFeedbackPattern(events: [
                HapticFeedbackEvent(time: 0.000, intensity: clampedIntensity * 0.60, sharpness: 0.35, duration: 0.035),
                HapticFeedbackEvent(time: 0.090, intensity: clampedIntensity * 0.75, sharpness: 0.50, duration: 0.035),
                HapticFeedbackEvent(time: 0.180, intensity: clampedIntensity, sharpness: 0.70, duration: 0.035)
            ])
        case .down:
            return HapticFeedbackPattern(events: [
                HapticFeedbackEvent(time: 0.000, intensity: clampedIntensity, sharpness: 0.20, duration: 0.150),
                HapticFeedbackEvent(time: 0.260, intensity: clampedIntensity, sharpness: 0.20, duration: 0.150)
            ])
        case .stepBack:
            return HapticFeedbackPattern(events: [
                HapticFeedbackEvent(time: 0.000, intensity: clampedIntensity, sharpness: 0.20, duration: 0.180)
            ])
        case .hold:
            return HapticFeedbackPattern(events: [
                HapticFeedbackEvent(time: 0.000, intensity: clampedIntensity, sharpness: 0.90, duration: 0.030)
            ])
        }
    }
}

struct HapticFeedbackPattern: Equatable {
    var events: [HapticFeedbackEvent]
}

struct HapticFeedbackEvent: Equatable {
    var time: TimeInterval
    var intensity: Double
    var sharpness: Double
    var duration: TimeInterval
}
