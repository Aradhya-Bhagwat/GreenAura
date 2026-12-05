import AVFoundation
import Foundation
import Observation

@Observable
@MainActor
final class AudioManager {
    private final class ObserverBag: @unchecked Sendable {
        var tokens: [NSObjectProtocol] = []
        deinit {
            for token in tokens {
                NotificationCenter.default.removeObserver(token)
            }
        }
    }

    private var player: AVAudioPlayer?
    private let observerBag = ObserverBag()

    var isPlaying: Bool = false
    var isMuted: Bool = false
    var lastErrorMessage: String?

    /// Invoked when an OS audio interruption (e.g., call) or headphone disconnect pauses playback.
    var onExternalPause: (() -> Void)?

    init() {
        registerAudioSessionObservers()
    }

    func playSound(fileName: String = "homecoming-tranquilium") {
        lastErrorMessage = nil

        // Prevent duplicate overlapping players if playSound is called repeatedly.
        stopPlayerOnly()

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
            if audioPlayer.play() {
                player = audioPlayer
                isPlaying = true
            } else {
                lastErrorMessage = "Audio playback did not start."
                isPlaying = false
            }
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
        try? AVAudioSession.sharedInstance().setActive(true)
        player.volume = isMuted ? 0.0 : 0.85
        if player.play() {
            isPlaying = true
        }
    }

    func toggleMute() {
        isMuted.toggle()
        player?.volume = isMuted ? 0.0 : 0.85
    }

    func stopSound() {
        stopPlayerOnly()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func stopPlayerOnly() {
        player?.stop()
        player = nil
        isPlaying = false
    }

    private func registerAudioSessionObservers() {
        let center = NotificationCenter.default
        let interruptionToken = center.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let typeRaw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let optionsRaw = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt
            Task { @MainActor [weak self] in
                self?.handleInterruption(typeRaw: typeRaw, optionsRaw: optionsRaw)
            }
        }

        let routeToken = center.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let reasonRaw = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            Task { @MainActor [weak self] in
                self?.handleRouteChange(reasonRaw: reasonRaw)
            }
        }

        observerBag.tokens = [interruptionToken, routeToken]
    }

    private func handleInterruption(typeRaw: UInt?, optionsRaw: UInt?) {
        guard let typeRaw, let type = AVAudioSession.InterruptionType(rawValue: typeRaw) else { return }
        switch type {
        case .began:
            if isPlaying {
                pauseSound()
                onExternalPause?()
            }
        case .ended:
            if let optionsRaw {
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsRaw)
                if options.contains(.shouldResume) && player != nil && !isPlaying {
                    // Keep UI in charge via pause/resume; do not surprise the user with sudden loud playback.
                    GreenAuraLog.audio.info("Audio interruption ended; awaiting user resume.")
                }
            }
        @unknown default:
            break
        }
    }

    private func handleRouteChange(reasonRaw: UInt?) {
        guard let reasonRaw,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonRaw) else { return }
        if reason == .oldDeviceUnavailable && isPlaying {
            pauseSound()
            onExternalPause?()
        }
    }
}
