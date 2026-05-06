import Testing
@testable import PitaCam

struct HapticDirectionGuideTests {
    @Test func centeredGroupProducesNoHapticDirection() {
        let decision = HapticDirectionGuideResolver.resolve(groupCenterX: 0.50, groupCenterY: 0.48)

        #expect(decision.direction == .none)
        #expect(decision.intensity == 0)
    }

    @Test func leftShiftGuidesPhoneRight() {
        let decision = HapticDirectionGuideResolver.resolve(groupCenterX: 0.35, groupCenterY: 0.48)

        #expect(decision.direction == .right)
        #expect(decision.intensity > 0)
    }

    @Test func rightShiftGuidesPhoneLeft() {
        let decision = HapticDirectionGuideResolver.resolve(groupCenterX: 0.66, groupCenterY: 0.48)

        #expect(decision.direction == .left)
        #expect(decision.intensity > 0)
    }

    @Test func upperShiftGuidesPhoneDown() {
        let decision = HapticDirectionGuideResolver.resolve(groupCenterX: 0.50, groupCenterY: 0.30)

        #expect(decision.direction == .down)
        #expect(decision.intensity > 0)
    }

    @Test func lowerShiftGuidesPhoneUp() {
        let decision = HapticDirectionGuideResolver.resolve(groupCenterX: 0.50, groupCenterY: 0.66)

        #expect(decision.direction == .up)
        #expect(decision.intensity > 0)
    }

    @Test func largerAxisWinsWhenBothAxesAreShifted() {
        let decision = HapticDirectionGuideResolver.resolve(groupCenterX: 0.36, groupCenterY: 0.36)

        #expect(decision.direction == .right)
    }
}
