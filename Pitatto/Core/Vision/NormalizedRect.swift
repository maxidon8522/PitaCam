import Foundation

struct NormalizedRect: Equatable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    var minX: Double { x }
    var minY: Double { y }
    var maxX: Double { x + width }
    var maxY: Double { y + height }
    var centerX: Double { x + width / 2.0 }
    var centerY: Double { y + height / 2.0 }
}
