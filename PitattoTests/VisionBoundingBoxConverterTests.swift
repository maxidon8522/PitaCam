import CoreGraphics
import Testing
@testable import PitaCam

struct VisionBoundingBoxConverterTests {
    @Test func convertsVisionBottomLeftBoxToTopLeftNormalizedBox() {
        let converted = VisionBoundingBoxConverter.convertToTopLeftNormalized(
            CGRect(x: 0.20, y: 0.30, width: 0.40, height: 0.10)
        )

        #expect(converted.x == 0.20)
        #expect(converted.y == 0.60)
        #expect(converted.width == 0.40)
        #expect(converted.height == 0.10)
    }

    @Test func clampsOutOfRangeValues() {
        let converted = VisionBoundingBoxConverter.convertToTopLeftNormalized(
            CGRect(x: -0.10, y: -0.20, width: 1.30, height: 1.40)
        )

        #expect(converted.x == 0.0)
        #expect(converted.y == 0.0)
        #expect(converted.width == 1.0)
        #expect(converted.height == 1.0)
    }
}
