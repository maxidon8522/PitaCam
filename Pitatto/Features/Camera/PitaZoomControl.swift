import SwiftUI

struct PitaZoomControl: View {
    let selectedZoomLevel: CameraZoomLevel
    let availableZoomLevels: [CameraZoomLevel]
    let setZoomLevel: (CameraZoomLevel) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(CameraZoomLevel.allCases) { zoomLevel in
                Button {
                    setZoomLevel(zoomLevel)
                } label: {
                    Text(zoomLevel.label)
                        .font(.footnote.weight(.semibold))
                        .frame(width: 46, height: 34)
                        .background(background(for: zoomLevel), in: Capsule())
                        .foregroundStyle(foregroundStyle(for: zoomLevel))
                }
                .buttonStyle(.plain)
                .disabled(!availableZoomLevels.contains(zoomLevel))
                .opacity(availableZoomLevels.contains(zoomLevel) ? 1.0 : 0.34)
                .accessibilityLabel("\(zoomLevel.label) zoom")
            }
        }
        .padding(5)
        .background {
            Capsule()
                .fill(PitaDesignTokens.cameraOverlay)
                .background(.regularMaterial, in: Capsule())
        }
        .overlay {
            Capsule()
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        }
    }

    private func background(for zoomLevel: CameraZoomLevel) -> Color {
        selectedZoomLevel == zoomLevel ? .white.opacity(0.92) : .clear
    }

    private func foregroundStyle(for zoomLevel: CameraZoomLevel) -> Color {
        selectedZoomLevel == zoomLevel ? .black : .white
    }
}
