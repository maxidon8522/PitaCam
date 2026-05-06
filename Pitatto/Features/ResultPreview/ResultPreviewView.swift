import SwiftUI

struct ResultPreviewView: View {
    @StateObject private var viewModel: ResultPreviewViewModel
    @ObservedObject var settingsViewModel: SettingsViewModel
    let result: CaptureResult
    let retake: () -> Void

    init(
        result: CaptureResult,
        settingsViewModel: SettingsViewModel,
        retake: @escaping () -> Void
    ) {
        self.result = result
        self.settingsViewModel = settingsViewModel
        self.retake = retake
        _viewModel = StateObject(wrappedValue: ResultPreviewViewModel(
            result: result,
            settings: settingsViewModel.settings,
            reviewPromptHandler: settingsViewModel.handleSaveOrShareCompleted
        ))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                previewImage
                controlPanel
                if settingsViewModel.shouldShowAds {
                    AdBannerView()
                }
            }

            if let statusMessage = viewModel.statusMessage {
                statusToast(statusMessage)
                    .padding(.bottom, settingsViewModel.shouldShowAds ? 176 : 132)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(PitaDesignTokens.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: settingsViewModel.settings) { _, settings in
            viewModel.updateSettings(settings)
        }
        .sheet(item: $viewModel.sharePayload) { payload in
            ShareSheetView(image: payload.image) { completed in
                if completed {
                    viewModel.shareCompleted()
                }
            }
        }
    }

    private var previewImage: some View {
        ZStack {
            Image(uiImage: result.image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .padding(.horizontal, 10)
                .padding(.top, 8)

            if viewModel.shouldShowWatermark {
                Text("PitaCam")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.72))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 30)
                    .padding(.bottom, 22)
            }

            NavigationLink {
                SettingsView(viewModel: settingsViewModel)
            } label: {
                Image(systemName: "gearshape")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay {
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(.top, 22)
            .padding(.trailing, 24)

            previewMetrics
                .padding(.horizontal, 22)
                .padding(.bottom, 18)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .background(Color.black)
    }

    private var controlPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Share Template", selection: $viewModel.selectedTemplate) {
                ForEach(ShareTemplate.allCases) { template in
                    Text(template.rawValue).tag(template)
                }
            }
            .pickerStyle(.segmented)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    actionButtons
                }

                VStack(spacing: 10) {
                    actionButtons
                }
            }
            .tint(PitaDesignTokens.accent)
        }
        .font(.footnote)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .background(PitaDesignTokens.background)
    }

    private var previewMetrics: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                previewMetricViews
            }

            VStack(alignment: .leading, spacing: 8) {
                previewMetricViews
            }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        Button(action: retake) {
            Label("Retake", systemImage: "arrow.counterclockwise")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)

        Button(action: viewModel.save) {
            Label("Save", systemImage: "square.and.arrow.down")
                .frame(maxWidth: .infinity)
        }
        .disabled(viewModel.isSaving)
        .buttonStyle(.borderedProminent)
        .controlSize(.large)

        Button(action: viewModel.share) {
            Label("Share", systemImage: "square.and.arrow.up")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    @ViewBuilder
    private var previewMetricViews: some View {
        if let scoreText = viewModel.pitaScoreText {
            previewMetric(title: "Score", value: scoreText.replacingOccurrences(of: "Pita Score: ", with: ""))
        }
        previewMetric(title: "Detected", value: "\(result.detectedFaceCount)")
        previewMetric(title: "Expected", value: "\(result.expectedFaceCount)")
    }

    private func previewMetric(title: String, value: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.62))
                .lineLimit(1)
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            Capsule()
                .fill(Color.black.opacity(0.42))
                .background(.ultraThinMaterial, in: Capsule())
        }
        .overlay {
            Capsule()
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        }
    }

    private func statusToast(_ message: String) -> some View {
        Label(message, systemImage: message == "Saved" ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                Capsule()
                    .fill(Color.black.opacity(0.72))
                    .background(.regularMaterial, in: Capsule())
            }
            .overlay {
                Capsule()
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            }
    }
}
