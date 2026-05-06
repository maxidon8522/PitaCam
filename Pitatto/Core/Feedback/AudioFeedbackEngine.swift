import AVFoundation
import Foundation

protocol AudioFeedbackEngineProtocol: AnyObject {
    func updateScoreTone(score: Int)
    func playDirectionCue(_ cue: DirectionCue)
    func playReadyCue()
    func stopScoreTone()
    func stopAll()
}

final class AudioFeedbackEngine: AudioFeedbackEngineProtocol {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var phase: Double = 0
    private var frequency: Double = 220
    private var baseVolume: Double = 0
    private var outputVolume: Double = 0
    private var isScoreToneActive = false
    private var lastScorePulseDate: Date?
    private var lastCueDate: Date?
    private var pendingTransientResetID = UUID()

    func updateScoreTone(score: Int) {
        guard let interval = FeedbackPatterns.scorePulseInterval(for: score) else {
            stopScoreTone()
            return
        }

        let now = Date()
        if let lastScorePulseDate, now.timeIntervalSince(lastScorePulseDate) < interval {
            return
        }
        lastScorePulseDate = now

        frequency = FeedbackPatterns.scoreFrequency(for: score)
        baseVolume = FeedbackPatterns.scoreVolume(for: score)
        isScoreToneActive = true

        startEngineIfNeeded()
        playTransientTone(AudioTone(frequency: frequency, duration: 0.075, volume: baseVolume))
    }

    func playDirectionCue(_ cue: DirectionCue) {
        guard let pattern = FeedbackPatterns.soundPattern(for: cue) else { return }

        let now = Date()
        if let lastCueDate, now.timeIntervalSince(lastCueDate) < 0.700 {
            return
        }
        lastCueDate = now

        startEngineIfNeeded()
        duckScoreTone()

        for (index, tone) in pattern.tones.enumerated() {
            let delay = pattern.interval * Double(index)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.playTransientTone(tone)
            }
        }
    }

    func playReadyCue() {
        let pattern = FeedbackPatterns.readyCuePattern()
        startEngineIfNeeded()

        for (index, tone) in pattern.tones.enumerated() {
            let delay = pattern.interval * Double(index)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.playTransientTone(tone)
            }
        }
    }

    func stopScoreTone() {
        isScoreToneActive = false
        outputVolume = 0
        lastScorePulseDate = nil
        pendingTransientResetID = UUID()
    }

    func stopAll() {
        stopScoreTone()
        engine.stop()
    }

    private func startEngineIfNeeded() {
        if sourceNode == nil {
            let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
            let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
                guard let self else { return noErr }

                let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
                let sampleRate = 44_100.0
                let phaseIncrement = (2.0 * Double.pi * self.frequency) / sampleRate

                for frame in 0..<Int(frameCount) {
                    let primary = sin(self.phase)
                    let softHarmonic = sin(self.phase * 2.0) * 0.18
                    let sample = Float((primary + softHarmonic) * self.outputVolume)
                    self.phase += phaseIncrement
                    if self.phase > 2.0 * Double.pi {
                        self.phase -= 2.0 * Double.pi
                    }

                    for buffer in ablPointer {
                        guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                        data[frame] = sample
                    }
                }

                return noErr
            }
            sourceNode = node
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
        }

        guard !engine.isRunning else { return }
        try? engine.start()
    }

    private func duckScoreTone() {
        guard isScoreToneActive else { return }
        let originalVolume = baseVolume
        outputVolume = originalVolume * 0.40
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.350) { [weak self] in
            guard let self, self.isScoreToneActive else { return }
            self.outputVolume = self.baseVolume
        }
    }

    private func playTransientTone(_ tone: AudioTone) {
        let previousFrequency = frequency
        let previousVolume = outputVolume
        let resetID = UUID()
        pendingTransientResetID = resetID
        frequency = tone.frequency
        outputVolume = min(max(previousVolume, tone.volume), 0.14)

        DispatchQueue.main.asyncAfter(deadline: .now() + tone.duration * 0.72) { [weak self] in
            guard let self, self.pendingTransientResetID == resetID else { return }
            self.outputVolume *= 0.35
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + tone.duration) { [weak self] in
            guard let self else { return }
            guard self.pendingTransientResetID == resetID else { return }
            self.frequency = previousFrequency
            self.outputVolume = 0.0
        }
    }
}
