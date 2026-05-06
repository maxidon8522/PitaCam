import Foundation

struct DetectedFace: Equatable, Identifiable {
    var id: Int
    var boundingBox: NormalizedRect
    var timestamp: Date

    var centerX: Double { boundingBox.centerX }
    var centerY: Double { boundingBox.centerY }
    var width: Double { boundingBox.width }
    var height: Double { boundingBox.height }
    var minX: Double { boundingBox.minX }
    var maxX: Double { boundingBox.maxX }
    var minY: Double { boundingBox.minY }
    var maxY: Double { boundingBox.maxY }
}
