import SwiftUI

enum PitaDesignTokens {
    static let background = Color.black
    static let groupedBackground = Color(red: 0.055, green: 0.055, blue: 0.065)
    static let cameraOverlay = Color.black.opacity(0.54)
    static let primaryText = Color.white
    static let secondaryText = Color.white.opacity(0.68)
    static let tertiaryText = Color.white.opacity(0.38)
    static let accent = Color(red: 0.20, green: 0.56, blue: 1.0)
    static let subtleFill = Color.white.opacity(0.12)
    static let cardFill = Color.white.opacity(0.08)
    static let cardStroke = Color.white.opacity(0.18)
    static let neutralStroke = Color.white.opacity(0.10)

    static let outerMargin: CGFloat = 22
    static let sectionSpacing: CGFloat = 30
    static let rowPadding: CGFloat = 16
    static let cardRadius: CGFloat = 26
    static let buttonRadius: CGFloat = 24
}

struct PitaGlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(14)
            .background {
                RoundedRectangle(cornerRadius: PitaDesignTokens.cardRadius, style: .continuous)
                    .fill(PitaDesignTokens.cameraOverlay)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: PitaDesignTokens.cardRadius, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: PitaDesignTokens.cardRadius, style: .continuous)
                    .stroke(PitaDesignTokens.cardStroke, lineWidth: 1)
            }
    }
}

struct PitaSectionCard<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PitaDesignTokens.secondaryText)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                content
            }
            .background {
                RoundedRectangle(cornerRadius: PitaDesignTokens.cardRadius, style: .continuous)
                    .fill(PitaDesignTokens.cardFill)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: PitaDesignTokens.cardRadius, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: PitaDesignTokens.cardRadius, style: .continuous)
                    .stroke(PitaDesignTokens.neutralStroke, lineWidth: 1)
            }
        }
    }
}

struct PitaMetricPill: View {
    let title: String
    let value: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.82))
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(2)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct PitaSettingsRow<Content: View>: View {
    let title: String
    var subtitle: String?
    var systemImage: String?
    let content: Content

    init(
        _ title: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 13) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(PitaDesignTokens.accent)
                    .frame(width: 25)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(PitaDesignTokens.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(PitaDesignTokens.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 12)
            content
        }
        .padding(.horizontal, PitaDesignTokens.rowPadding)
        .padding(.vertical, 14)
    }
}

struct PitaDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, PitaDesignTokens.rowPadding)
    }
}
