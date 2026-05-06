import Foundation
import Testing
@testable import PitaCam

struct FeedbackPatternTests {
    @Test func scoreToneFrequencyMatchesSpecFormula() {
        #expect(FeedbackPatterns.scoreFrequency(for: 0) == 220.0)
        #expect(FeedbackPatterns.scoreFrequency(for: 50) == 550.0)
        #expect(FeedbackPatterns.scoreFrequency(for: 100) == 880.0)
    }

    @Test func scoreTonePulseIntervalsMatchSpec() {
        #expect(FeedbackPatterns.scorePulseInterval(for: 39) == 1.400)
        #expect(FeedbackPatterns.scorePulseInterval(for: 40) == 0.950)
        #expect(FeedbackPatterns.scorePulseInterval(for: 70) == 0.650)
        #expect(FeedbackPatterns.scorePulseInterval(for: 88) == nil)
    }

    @Test func directionCueSoundPatternsStaySoftAndShort() throws {
        let left = try #require(FeedbackPatterns.soundPattern(for: .left))
        #expect(left.tones.map { $0.frequency } == [300])
        #expect(left.interval == 0.120)

        let right = try #require(FeedbackPatterns.soundPattern(for: .right))
        #expect(right.tones.map { $0.frequency } == [460])
        #expect(right.interval == 0.120)

        let up = try #require(FeedbackPatterns.soundPattern(for: .up))
        #expect(up.tones.map { $0.frequency } == [420])
        #expect(up.interval == 0.120)

        let down = try #require(FeedbackPatterns.soundPattern(for: .down))
        #expect(down.tones.map { $0.frequency } == [360])
        #expect(down.interval == 0.120)

        let stepBack = try #require(FeedbackPatterns.soundPattern(for: .stepBack))
        #expect(stepBack.tones.map { $0.frequency } == [240])
        #expect(stepBack.interval == 0.120)

        #expect(FeedbackPatterns.soundPattern(for: .hold) == nil)
    }

    @Test func readyCueUsesTwoSoftTonesAtThreshold() {
        let pattern = FeedbackPatterns.readyCuePattern()

        #expect(FeedbackPatterns.readyCueThreshold == 88)
        #expect(pattern.tones.map { $0.frequency } == [500, 620])
        #expect(pattern.tones.count == 2)
        #expect(pattern.interval == 0.100)
        #expect(pattern.tones.allSatisfy { $0.volume <= 0.13 })
    }

    @Test func hapticPatternTimingsMatchSpec() throws {
        #expect(try #require(FeedbackPatterns.hapticPattern(for: .left, intensity: 0.50)).events.map { $0.time } == [0.000, 0.220])
        #expect(try #require(FeedbackPatterns.hapticPattern(for: .right, intensity: 0.50)).events.map { $0.time } == [0.000, 0.080, 0.160])
        #expect(try #require(FeedbackPatterns.hapticPattern(for: .up, intensity: 0.50)).events.map { $0.time } == [0.000, 0.090, 0.180])
        #expect(try #require(FeedbackPatterns.hapticPattern(for: .down, intensity: 0.50)).events.map { $0.time } == [0.000, 0.260])
        #expect(try #require(FeedbackPatterns.hapticPattern(for: .stepBack, intensity: 0.50)).events.map { $0.time } == [0.000])
        #expect(try #require(FeedbackPatterns.hapticPattern(for: .hold, intensity: 0.50)).events.map { $0.time } == [0.000])
    }
}
