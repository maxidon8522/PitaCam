import CoreGraphics

enum CaptureAspectRatio {
    static let landscapeWidthRatio: CGFloat = 4
    static let landscapeHeightRatio: CGFloat = 3

    static func fourThreeCanvasSize(for size: CGSize, fallback: CGSize = CGSize(width: 1440, height: 1080)) -> CGSize {
        guard size.width > 0, size.height > 0 else { return fallback }

        if size.height > size.width {
            let height = size.height
            return CGSize(width: height * landscapeHeightRatio / landscapeWidthRatio, height: height)
        }

        let width = size.width
        return CGSize(width: width, height: width * landscapeHeightRatio / landscapeWidthRatio)
    }
}
