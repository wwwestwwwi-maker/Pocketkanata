import AVFoundation

final class SoundPlayer {
    static let shared = SoundPlayer()

    private var players: [AVAudioPlayer] = []
    private let soundData: Data?

    private init() {
        // Use the device speaker and allow other app audio to continue.
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers, .defaultToSpeaker])
            try session.setActive(true)
        } catch {
            print("Audio session setup failed: \(error)")
        }

        if let url = Bundle.main.url(forResource: "popue", withExtension: "mp3") {
            soundData = try? Data(contentsOf: url)
        } else {
            soundData = nil
            print("Missing bundled audio: popue.mp3")
        }
    }

    func play() {
        guard let soundData else {
            print("Cannot play tap sound: popue.mp3 was not bundled")
            return
        }

        players.removeAll { !$0.isPlaying }
        do {
            let player = try AVAudioPlayer(data: soundData)
            player.volume = 1.0
            player.prepareToPlay()
            if player.play() {
                players.append(player)
            }
        } catch {
            print("Tap sound playback failed: \(error)")
        }
    }
}
