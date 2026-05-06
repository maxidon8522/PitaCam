import Foundation
@testable import PitaCam

func testFace(id: Int, x: Double, y: Double, width: Double, height: Double) -> DetectedFace {
    DetectedFace(
        id: id,
        boundingBox: NormalizedRect(x: x, y: y, width: width, height: height),
        timestamp: Date(timeIntervalSince1970: 0)
    )
}
