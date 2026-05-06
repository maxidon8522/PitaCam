import CoreGraphics
import Foundation

enum VisionBoundingBoxConverter {
    static func convertToTopLeftNormalized(_ visionBoundingBox: CGRect) -> NormalizedRect {
        let x = clamp(Double(visionBoundingBox.origin.x), 0.0, 1.0)
        let width = clamp(Double(visionBoundingBox.width), 0.0, 1.0 - x)
        let height = clamp(Double(visionBoundingBox.height), 0.0, 1.0)
        let y = clamp(1.0 - Double(visionBoundingBox.origin.y) - height, 0.0, 1.0)

        return NormalizedRect(
            x: x,
            y: y,
            width: width,
            height: clamp(height, 0.0, 1.0 - y)
        )
    }
}
