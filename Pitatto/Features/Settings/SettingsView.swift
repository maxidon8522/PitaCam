import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: PitaDesignTokens.sectionSpacing) {
                PitaSectionCard("Capture") {
                    toggleRow("Auto Capture", systemImage: "camera.aperture", isOn: binding(
                        get: { viewModel.settings.autoCaptureEnabled },
                        set: viewModel.setAutoCaptureEnabled
                    ))
                }

                PitaSectionCard("Feedback") {
                    toggleRow("Sound Feedback", systemImage: "speaker.wave.2", isOn: binding(
                        get: { viewModel.settings.soundFeedbackEnabled },
                        set: viewModel.setSoundFeedbackEnabled
                    ))
                    PitaDivider()
                    toggleRow("Haptic Feedback", systemImage: "iphone.radiowaves.left.and.right", isOn: binding(
                        get: { viewModel.settings.hapticFeedbackEnabled },
                        set: viewModel.setHapticFeedbackEnabled
                    ))
                    PitaDivider()
                    toggleRow("Invert Left/Right Guidance", systemImage: "arrow.left.arrow.right", isOn: binding(
                        get: { viewModel.settings.invertHorizontalGuidance },
                        set: viewModel.setInvertHorizontalGuidance
                    ))
                    PitaDivider()
                    toggleRow("Invert Up/Down Guidance", systemImage: "arrow.up.arrow.down", isOn: binding(
                        get: { viewModel.settings.invertVerticalGuidance },
                        set: viewModel.setInvertVerticalGuidance
                    ))
                }

                PitaSectionCard("Display") {
                    toggleRow("Show Pita Score", systemImage: "gauge.with.dots.needle.67percent", isOn: binding(
                        get: { viewModel.settings.showPitaScore },
                        set: viewModel.setShowPitaScore
                    ))
                    PitaDivider()
                    toggleRow("Show PitaCam Watermark", systemImage: "textformat", isOn: binding(
                        get: { viewModel.settings.showPitaCamWatermark },
                        set: viewModel.setShowPitaCamWatermark
                    ))
                }

                PitaSectionCard("Plan") {
                    Button {
                        viewModel.beginRemoveAdsPurchase()
                    } label: {
                        PitaSettingsRow(
                            "Remove Ads",
                            subtitle: viewModel.removeAdsSubtitle,
                            systemImage: "rectangle.badge.minus"
                        ) {
                            if viewModel.isPurchaseInProgress {
                                ProgressView()
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(PitaDesignTokens.tertiaryText)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isPurchaseInProgress)

                    PitaDivider()

                    Button {
                        viewModel.restorePurchase()
                    } label: {
                        PitaSettingsRow("Restore Purchase", systemImage: "arrow.clockwise") {
                            EmptyView()
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isPurchaseInProgress)
                }

                PitaSectionCard("Support") {
                    Button {
                        viewModel.ratePitaCam()
                    } label: {
                        PitaSettingsRow("Rate PitaCam", systemImage: "star") {
                            EmptyView()
                        }
                    }
                    .buttonStyle(.plain)

                    PitaDivider()

                    NavigationLink {
                        PrivacyView()
                    } label: {
                        PitaSettingsRow("Privacy", systemImage: "hand.raised") {
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(PitaDesignTokens.tertiaryText)
                        }
                    }
                    .buttonStyle(.plain)
                }

                if viewModel.shouldShowAds {
                    AdBannerView()
                }
            }
            .padding(.horizontal, PitaDesignTokens.outerMargin)
            .padding(.vertical, 18)
        }
        .background(PitaDesignTokens.groupedBackground.ignoresSafeArea())
        .navigationTitle("Settings")
        .task {
            await viewModel.loadPurchaseProducts()
        }
        .alert(
            "Purchase",
            isPresented: binding(
                get: { viewModel.purchaseErrorMessage != nil },
                set: { if !$0 { viewModel.purchaseErrorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {
                viewModel.purchaseErrorMessage = nil
            }
        } message: {
            Text(viewModel.purchaseErrorMessage ?? "")
        }
    }

    private func binding(get: @escaping () -> Bool, set: @escaping (Bool) -> Void) -> Binding<Bool> {
        Binding(get: get, set: set)
    }

    private func toggleRow(_ title: String, systemImage: String, isOn: Binding<Bool>) -> some View {
        PitaSettingsRow(title, systemImage: systemImage) {
            Toggle(title, isOn: isOn)
                .labelsHidden()
                .tint(PitaDesignTokens.accent)
        }
    }
}
