import AVFoundation
import Observation

@Observable
@MainActor
final class AudioManager {
    private var player: AVAudioPlayer?

    var isPlaying: Bool = false
    var isMuted: Bool = false
    var lastErrorMessage: String?

    func playSound(fileName: String = "homecoming-tranquilium") {
        lastErrorMessage = nil

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            GreenAuraLog.audio.error("AVAudioSession setup failed: \(error.localizedDescription)")
        }

        guard let url = Bundle.main.url(forResource: fileName, withExtension: "mp3") else {
            lastErrorMessage = "Audio track unavailable."
            GreenAuraLog.audio.warning("Missing audio resource: \(fileName).mp3")
            return
        }

        do {
            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer.numberOfLoops = -1
            audioPlayer.volume = isMuted ? 0.0 : 0.85
            audioPlayer.prepareToPlay()
            audioPlayer.play()
            player = audioPlayer
            isPlaying = true
        } catch {
            lastErrorMessage = "Could not start soothing audio."
            GreenAuraLog.audio.error("AVAudioPlayer failed: \(error.localizedDescription)")
            isPlaying = false
        }
    }

    func pauseSound() {
        player?.pause()
        isPlaying = false
    }

    func resumeSound() {
        guard let player else { return }
        player.play()
        isPlaying = true
    }

    func toggleMute() {
        isMuted.toggle()
        player?.volume = isMuted ? 0.0 : 0.85
    }

    func stopSound() {
        player?.stop()
        player = nil
        isPlaying = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
