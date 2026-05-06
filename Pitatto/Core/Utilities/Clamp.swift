import Foundation

func clamp<T: Comparable>(_ value: T, _ lowerBound: T, _ upperBound: T) -> T {
    min(max(value, lowerBound), upperBound)
}
