import AVFoundation

final class SoundPlayer {
    static let shared = SoundPlayer()

    private var players: [AVAudioPlayer] = []
    private var data: Data?

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        if let url = Bundle.main.url(forResource: "popue", withExtension: "mp3") {
            data = try? Data(contentsOf: url)
        }
    }

    /// Plays the "popue" sound. Overlapping taps play over each other.
    func play() {
        guard let data = data else { return }
        players.removeAll { !$0.isPlaying }
        if let p = try? AVAudioPlayer(data: data) {
            p.prepareToPlay()
            p.play()
            players.append(p)
        }
    }
}
