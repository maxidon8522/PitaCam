import AVFoundation
import MediaPlayer
import QuartzCore
import SwiftUI
import UIKit

final class VolumeButtonShutterController: NSObject {
    var onVolumeButtonPressed: (() -> Void)?

    private let audioSession = AVAudioSession.sharedInstance()
    private var observation: NSKeyValueObservation?
    private var lastTriggerAt: CFTimeInterval = 0
    private weak var volumeView: MPVolumeView?

    func attachHiddenVolumeView(to view: UIView) {
        guard volumeView == nil else { return }

        let volumeView = MPVolumeView(frame: CGRect(x: -1000, y: -1000, width: 1, height: 1))
        volumeView.alpha = 0.01
        view.addSubview(volumeView)
        self.volumeView = volumeView
    }

    func start() {
        do {
            try audioSession.setCategory(.ambient, options: [.mixWithOthers])
            try audioSession.setActive(true)
        } catch {
            return
        }

        observation?.invalidate()
        observation = audioSession.observe(\.outputVolume, options: [.new]) { [weak self] _, _ in
            self?.handleVolumeChanged()
        }
    }

    func stop() {
        observation?.invalidate()
        observation = nil
    }

    private func handleVolumeChanged() {
        let now = CACurrentMediaTime()
        guard now - lastTriggerAt > 0.5 else { return }
        lastTriggerAt = now

        DispatchQueue.main.async { [weak self] in
            self?.onVolumeButtonPressed?()
        }
    }
}

struct HiddenVolumeButtonView: UIViewRepresentable {
    let controller: VolumeButtonShutterController

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        controller.attachHiddenVolumeView(to: view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        controller.attachHiddenVolumeView(to: uiView)
    }
}
