import SwiftUI

struct CameraView: View {
    @StateObject private var viewModel = CameraViewModel()
    @ObservedObject var settingsViewModel: SettingsViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var isSettingsPresented = false
    @State private var currentPinchScale: CGFloat = 1.0
    @State private var isPinching = false
    @State private var volumeButtonShutterController = VolumeButtonShutterController()

    var body: some View {
        ZStack {
            switch viewModel.permissionState {
            case .authorized:
                if let captureResult = viewModel.captureResult {
                    ResultPreviewView(
                        result: captureResult,
                        settingsViewModel: settingsViewModel,
                        retake: viewModel.resetAutoCaptureForRetake
                    )
                } else {
                    cameraContent
                }
            case .notDetermined, .denied, .restricted:
                CameraPermissionView(
                    state: viewModel.permissionState,
                    requestAccess: viewModel.requestCameraAccess,
                    openSettings: viewModel.openSettings
                )
            }
        }
        .navigationTitle("PitaCam")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isSettingsPresented = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 38, height: 38)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Settings")
            }
        }
        .sheet(isPresented: $isSettingsPresented) {
            NavigationStack {
                SettingsView(viewModel: settingsViewModel)
            }
        }
        .onAppear {
            configureVolumeButtonShutter()
            viewModel.updateSettings(settingsViewModel.settings)
            viewModel.refreshPermissionState()
            if viewModel.permissionState == .authorized {
                viewModel.configureAndStartSession()
                volumeButtonShutterController.start()
            }
        }
        .onDisappear {
            volumeButtonShutterController.stop()
            viewModel.stopSession()
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                viewModel.refreshPermissionState()
                if viewModel.permissionState == .authorized {
                    viewModel.configureAndStartSession()
                    volumeButtonShutterController.start()
                }
            case .background, .inactive:
                volumeButtonShutterController.stop()
                viewModel.stopSession()
            @unknown default:
                break
            }
        }
        .onChange(of: settingsViewModel.settings) { _, settings in
            viewModel.updateSettings(settings)
        }
        .background {
            HiddenVolumeButtonView(controller: volumeButtonShutterController)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        }
        .preferredColorScheme(.dark)
    }

    private func configureVolumeButtonShutter() {
        volumeButtonShutterController.onVolumeButtonPressed = {
            guard viewModel.permissionState == .authorized else { return }
            guard viewModel.captureResult == nil, !isSettingsPresented else { return }
            viewModel.captureManually()
        }
    }

    private var cameraContent: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                CameraPreviewView(session: viewModel.sessionController.session)
                    .aspectRatio(3.0 / 4.0, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .contentShape(Rectangle())
                    .gesture(pinchGesture)

                VStack {
                    compactAnalysisStatusView
                        .padding(.top, 16)

                    VStack(spacing: 8) {
                        if let fallbackNotice = viewModel.fallbackNotice {
                            noticeText(fallbackNotice)
                        }

                        if let errorDescription = viewModel.error?.errorDescription {
                            noticeText(errorDescription)
                        }
                    }
                    .padding(.top, 8)

                    Spacer()

                    if isPinching {
                        zoomIndicator
                            .padding(.bottom, 24)
                    } else {
                        PitaZoomControl(
                            selectedZoomLevel: viewModel.selectedZoomLevel,
                            availableZoomLevels: viewModel.availableZoomLevels,
                            setZoomLevel: viewModel.setZoomLevel
                        )
                        .padding(.bottom, 16)
                    }
                }
            }
            
            Spacer()

            bottomControls
        }
        .background(Color.black.ignoresSafeArea())
    }

    private var bottomControls: some View {
        VStack(spacing: 18) {
            targetCountPicker
            manualCaptureButton
        }
        .padding(.vertical, 20)
        .padding(.bottom, 20)
    }

    private var compactAnalysisStatusView: some View {
        HStack(spacing: 12) {
            Label("\(viewModel.detectedFaceCount)/\(viewModel.expectedFaceCount)", systemImage: "person.2.fill")
            
            if viewModel.shouldShowPitaScore, let pitaScore = viewModel.pitaScore {
                Label("\(pitaScore)", systemImage: "gauge.with.dots.needle.67percent")
            }
            
            Label(directionCueText(viewModel.directionCue), systemImage: directionCueIcon(viewModel.directionCue))
        }
        .font(.caption.weight(.bold))
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private var manualCaptureButton: some View {
        Button(action: viewModel.captureManually) {
            ZStack {
                Circle()
                    .fill(.white)
                    .frame(width: 78, height: 78)
                Circle()
                    .stroke(.black.opacity(0.14), lineWidth: 1)
                    .frame(width: 68, height: 68)
                Image(systemName: "camera.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.black.opacity(0.82))
            }
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isCapturingPhoto)
        .opacity(viewModel.isCapturingPhoto ? 0.55 : 1.0)
        .accessibilityLabel("Capture photo")
    }

    private var targetCountPicker: some View {
        HStack(spacing: 6) {
            targetCountButton(.auto)
            ForEach(TargetCountSelection.supportedManualCounts, id: \.self) { count in
                targetCountButton(.manual(count))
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
        .accessibilityLabel("Target people count")
    }

    private func targetCountButton(_ selection: TargetCountSelection) -> some View {
        let isSelected = viewModel.targetCountSelection == selection

        return Button {
            viewModel.targetCountSelection = selection
        } label: {
            Text(selection.displayName)
                .font(.caption.weight(.bold))
                .foregroundStyle(isSelected ? .black : .white)
                .frame(minWidth: selection == .auto ? 52 : 34, minHeight: 34)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .background(isSelected ? Color.white : Color.white.opacity(0.10), in: Capsule())
        .accessibilityLabel(selection == .auto ? "Auto target people count" : "\(selection.displayName) target people count")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var zoomIndicator: some View {
        Text(String(format: "%.1fx", viewModel.currentZoomFactor))
            .font(.system(size: 32, weight: .semibold, design: .rounded))
            .foregroundStyle(.yellow)
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
            .background(.black.opacity(0.6), in: Capsule())
            .transition(.scale.combined(with: .opacity))
    }

    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { scale in
                if !isPinching {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isPinching = true
                    }
                    currentPinchScale = viewModel.currentZoomFactor
                }
                let newFactor = currentPinchScale * scale
                viewModel.setContinuousZoomFactor(newFactor)
            }
            .onEnded { _ in
                withAnimation(.easeInOut(duration: 0.2)) {
                    isPinching = false
                }
            }
    }

    private func noticeText(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.medium))
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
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

    private func directionCueIcon(_ cue: DirectionCue) -> String {
        switch cue {
        case .none:
            "minus"
        case .left:
            "arrow.left"
        case .right:
            "arrow.right"
        case .up:
            "arrow.up"
        case .down:
            "arrow.down"
        case .stepBack:
            "arrow.down.right.and.arrow.up.left"
        case .hold:
            "checkmark.circle.fill"
        }
    }

    private func directionCueText(_ cue: DirectionCue) -> String {
        switch cue {
        case .none:
            "None"
        case .left:
            "Left"
        case .right:
            "Right"
        case .up:
            "Up"
        case .down:
            "Down"
        case .stepBack:
            "Step Back"
        case .hold:
            "Hold"
        }
    }
}
