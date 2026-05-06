import UIKit

protocol ShareImageRendering {
    func render(
        result: CaptureResult,
        settings: AppSettings,
        template: ShareTemplate
    ) -> UIImage
}

struct ShareImageRenderer: ShareImageRendering {
    private enum Layout {
        static let fallbackSize = CGSize(width: 1440, height: 1080)
        static let watermarkMargin: CGFloat = 24
        static let watermarkOpacity: CGFloat = 0.72
        static let scoreCardInset: CGFloat = 24
        static let scoreCardPadding: CGFloat = 20
    }

    func render(
        result: CaptureResult,
        settings: AppSettings,
        template: ShareTemplate
    ) -> UIImage {
        let photoSize = validPhotoSize(for: result.image)
        let canvasSize = canvasSize(photoSize: photoSize, template: template)
        let format = UIGraphicsImageRendererFormat()
        format.scale = result.image.scale
        format.opaque = true

        return UIGraphicsImageRenderer(size: canvasSize, format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: canvasSize))

            let photoRect = CGRect(origin: .zero, size: photoSize)
            result.image.draw(in: aspectFitRect(imageSize: result.image.size, canvasSize: photoSize))

            if template == .scoreCard {
                drawScoreCard(result: result, settings: settings, photoSize: photoSize, canvasSize: canvasSize)
            }

            if settings.showPitaCamWatermark {
                drawWatermark(in: photoRect)
            }
        }
    }

    private func validPhotoSize(for image: UIImage) -> CGSize {
        CaptureAspectRatio.fourThreeCanvasSize(for: image.size, fallback: Layout.fallbackSize)
    }

    private func canvasSize(photoSize: CGSize, template: ShareTemplate) -> CGSize {
        guard template == .scoreCard else { return photoSize }
        return CGSize(width: photoSize.width, height: photoSize.height + max(148, photoSize.width * 0.16))
    }

    private func aspectFitRect(imageSize: CGSize, canvasSize: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return CGRect(origin: .zero, size: canvasSize)
        }

        let scale = min(canvasSize.width / imageSize.width, canvasSize.height / imageSize.height)
        let size = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return CGRect(
            x: (canvasSize.width - size.width) / 2,
            y: (canvasSize.height - size.height) / 2,
            width: size.width,
            height: size.height
        )
    }

    private func drawWatermark(in rect: CGRect) {
        let text = "PitaCam"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: max(18, rect.width * 0.032)),
            .foregroundColor: UIColor.white.withAlphaComponent(Layout.watermarkOpacity)
        ]
        let textSize = text.size(withAttributes: attributes)
        let point = CGPoint(
            x: rect.maxX - textSize.width - Layout.watermarkMargin,
            y: rect.maxY - textSize.height - Layout.watermarkMargin
        )
        text.draw(at: point, withAttributes: attributes)
    }

    private func drawScoreCard(result: CaptureResult, settings: AppSettings, photoSize: CGSize, canvasSize: CGSize) {
        var lines: [String] = []
        if settings.showPitaScore, let score = result.pitaScore {
            lines.append("Pita Score: \(score)")
        }
        lines.append("\(result.detectedFaceCount)/\(result.expectedFaceCount) faces")

        let font = UIFont.systemFont(ofSize: max(18, canvasSize.width * 0.034), weight: .semibold)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white
        ]
        let lineHeight = font.lineHeight
        let textWidth = lines.map { $0.size(withAttributes: attributes).width }.max() ?? 0
        let panelSize = CGSize(
            width: textWidth + Layout.scoreCardPadding * 2,
            height: CGFloat(lines.count) * lineHeight + CGFloat(max(0, lines.count - 1)) * 8 + Layout.scoreCardPadding * 2
        )
        let panelRect = CGRect(
            x: Layout.scoreCardInset,
            y: photoSize.height + (canvasSize.height - photoSize.height - panelSize.height) / 2,
            width: min(panelSize.width, canvasSize.width - Layout.scoreCardInset * 2),
            height: panelSize.height
        )

        let path = UIBezierPath(roundedRect: panelRect, cornerRadius: 8)
        UIColor.black.withAlphaComponent(0.58).setFill()
        path.fill()

        for (index, line) in lines.enumerated() {
            let point = CGPoint(
                x: panelRect.minX + Layout.scoreCardPadding,
                y: panelRect.minY + Layout.scoreCardPadding + CGFloat(index) * (lineHeight + 8)
            )
            line.draw(at: point, withAttributes: attributes)
        }
    }
}
