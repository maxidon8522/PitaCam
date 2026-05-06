import SwiftUI

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: PitaDesignTokens.sectionSpacing) {
                PitaSectionCard("Privacy") {
                    privacyRow("Images are processed on device.", systemImage: "photo")
                    PitaDivider()
                    privacyRow("Face rectangles are processed on device.", systemImage: "face.dashed")
                    PitaDivider()
                    privacyRow("No image or face data is uploaded.", systemImage: "icloud.slash")
                    PitaDivider()
                    privacyRow("No account is created.", systemImage: "person.crop.circle.badge.xmark")
                    PitaDivider()
                    privacyRow("Microphone and location data are not requested.", systemImage: "location.slash")
                }
            }
            .padding(.horizontal, PitaDesignTokens.outerMargin)
            .padding(.vertical, 18)
        }
        .background(PitaDesignTokens.groupedBackground.ignoresSafeArea())
        .navigationTitle("Privacy")
    }

    private func privacyRow(_ text: String, systemImage: String) -> some View {
        PitaSettingsRow(text, systemImage: systemImage) {
            EmptyView()
        }
    }
}
