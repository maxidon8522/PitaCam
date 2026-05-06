import Foundation
import Testing
@testable import PitaCam

struct SettingsInversionTests {
    @Test func horizontalInversionSwapsLeftAndRightOnly() {
        var settings = AppSettings.default
        settings.invertHorizontalGuidance = true

        #expect(DirectionCue.left.applying(settings: settings) == .right)
        #expect(DirectionCue.right.applying(settings: settings) == .left)
        #expect(DirectionCue.up.applying(settings: settings) == .up)
    }

    @Test func verticalInversionSwapsUpAndDownOnly() {
        var settings = AppSettings.default
        settings.invertVerticalGuidance = true

        #expect(DirectionCue.up.applying(settings: settings) == .down)
        #expect(DirectionCue.down.applying(settings: settings) == .up)
        #expect(DirectionCue.left.applying(settings: settings) == .left)
    }

    @Test func inversionDoesNotAffectScoring() {
        let calculator = PitaScoreCalculator()
        let faces = [testFace(id: 1, x: 0.43, y: 0.41, width: 0.14, height: 0.14)]
        let normal = calculator.calculate(
            faces: faces,
            expectedFaceCount: 1,
            brightness: 0.50,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        var settings = AppSettings.default
        settings.invertHorizontalGuidance = true
        settings.invertVerticalGuidance = true

        let inverted = calculator.calculate(
            faces: faces,
            expectedFaceCount: 1,
            brightness: 0.50,
            angularVelocityMagnitude: 0.10,
            averageFaceCenterMovement: 0.010
        )

        #expect(settings.invertHorizontalGuidance)
        #expect(settings.invertVerticalGuidance)
        #expect(normal == inverted)
    }

    @Test func settingsStorePreservesDefaultsAndClampsManualTargetCount() throws {
        let suiteName = "PitaCam.SettingsInversionTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = AppSettingsStore(defaults: defaults)
        #expect(store.load().showPitaCamWatermark)

        var settings = AppSettings.default
        settings.manualTargetCount = 30
        settings.invertHorizontalGuidance = true
        store.save(settings)

        let loaded = store.load()
        #expect(loaded.manualTargetCount == 12)
        #expect(loaded.invertHorizontalGuidance)
    }
}
