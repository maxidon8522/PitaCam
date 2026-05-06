import CoreHaptics
import Foundation
import UIKit

protocol HapticFeedbackEngineProtocol: AnyObject {
    func play(_ pattern: HapticFeedbackPattern)
    func stopAll()
}

final class HapticFeedbackEngine: HapticFeedbackEngineProtocol {
    private var engine: CHHapticEngine?
    private let supportsHaptics: Bool

    init() {
        supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        prepareEngineIfNeeded()
    }

    func play(_ pattern: HapticFeedbackPattern) {
        guard !pattern.events.isEmpty else { return }

        guard supportsHaptics else {
            playFallback(pattern)
            return
        }

        prepareEngineIfNeeded()
        guard let engine else {
            debugLog("Core Haptics engine unavailable; using fallback.")
            playFallback(pattern)
            return
        }

        if !playCoreHaptics(pattern, engine: engine) {
            playFallback(pattern)
        }
    }

    func stopAll() {
        engine?.stop()
        engine = nil
    }

    private func prepareEngineIfNeeded() {
        guard supportsHaptics, engine == nil else { return }

        do {
            let newEngine = try CHHapticEngine()
            newEngine.stoppedHandler = { [weak self] _ in
                self?.debugLog("Core Haptics engine stopped.")
                self?.engine = nil
            }
            newEngine.resetHandler = { [weak self] in
                self?.debugLog("Core Haptics engine reset.")
                self?.engine = nil
                self?.prepareEngineIfNeeded()
            }
            try newEngine.start()
            engine = newEngine
            debugLog("Core Haptics engine started.")
        } catch {
            debugLog("Core Haptics prepare failed: \(error.localizedDescription)")
            engine = nil
        }
    }

    @discardableResult
    private func playCoreHaptics(_ pattern: HapticFeedbackPattern, engine: CHHapticEngine) -> Bool {
        let events = pattern.events.map { event in
            CHHapticEvent(
                eventType: event.duration > 0.050 ? .hapticContinuous : .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(clamp(event.intensity, 0.0, 1.0))),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(clamp(event.sharpness, 0.0, 1.0)))
                ],
                relativeTime: event.time,
                duration: event.duration
            )
        }

        do {
            let hapticPattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: hapticPattern)
            try engine.start()
            try player.start(atTime: CHHapticTimeImmediate)
            debugLog("Played Core Haptics pattern.")
            return true
        } catch {
            debugLog("Core Haptics playback failed: \(error.localizedDescription)")
            self.engine = nil
            return false
        }
    }

    private func playFallback(_ pattern: HapticFeedbackPattern) {
        for event in pattern.events {
            DispatchQueue.main.asyncAfter(deadline: .now() + event.time) {
                let style: UIImpactFeedbackGenerator.FeedbackStyle = event.intensity > 0.65 ? .heavy : .light
                let generator = UIImpactFeedbackGenerator(style: style)
                generator.prepare()
                generator.impactOccurred(intensity: CGFloat(clamp(event.intensity, 0.0, 1.0)))
            }
        }
    }

    private func debugLog(_ message: String) {
        #if DEBUG
        print("[HapticFeedbackEngine] \(message)")
        #endif
    }
}
