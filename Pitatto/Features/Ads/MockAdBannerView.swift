import SwiftUI

struct MockAdBannerView: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "rectangle")
                .font(.caption2.weight(.semibold))
            Text("Ad")
                .font(.caption.weight(.medium))
        }
        .foregroundStyle(PitaDesignTokens.secondaryText)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(PitaDesignTokens.neutralStroke, lineWidth: 1)
            }
            .accessibilityLabel("Ad")
    }
}
