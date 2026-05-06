import AVFoundation
import Foundation

protocol ShutterSoundPlaying: AnyObject {
    func play()
}

final class ShutterSoundPlayer: ShutterSoundPlaying {
    private var player: AVAudioPlayer?

    init() {
        guard let url = Bundle.main.url(forResource: "shutter", withExtension: "caf")
            ?? Bundle.main.url(forResource: "shutter", withExtension: "wav") else {
            return
        }

        player = try? AVAudioPlayer(contentsOf: url)
        player?.numberOfLoops = 0
        player?.prepareToPlay()
    }

    func play() {
        guard let player else { return }
        player.stop()
        player.currentTime = 0
        player.play()
    }
}
