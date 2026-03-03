import AVFoundation

@MainActor
class AudioManager: ObservableObject {
    var player: AVAudioPlayer?
    
    // Plays a looping background track from the app bundle
    func playSound(fileName: String = "homecoming-tranquilium") {
        if let path = Bundle.main.path(forResource: fileName, ofType: "mp3") {
            do {
                player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
                player?.numberOfLoops = -1 
                player?.prepareToPlay() 
                player?.play()
            } catch {
                print("Audio Player Error: \(error.localizedDescription)")
            }
        }
    }
    
    // Safely stops the current audio playback
    func stopSound() {
        player?.stop()
        player = nil
    }
}
