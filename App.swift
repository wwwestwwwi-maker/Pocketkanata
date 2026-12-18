import SwiftUI
import AVFoundation

@main
struct PocketYumiApp: App {
    @StateObject private var game = GameState()
    @Environment(\.scenePhase) private var phase

    init() {
        Audio.configureSession()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(game)
                .preferredColorScheme(.light)
                .onChange(of: phase) { newPhase in
                    switch newPhase {
                    case .active:
                        Notifier.cancelAll()
                        Audio.configureSession()
                        game.becameActive()
                        if game.musicOn { MusicPlayer.shared.start() }
                    case .inactive, .background:
                        game.save()
                        Notifier.schedule(for: game)
                    @unknown default:
                        break
                    }
                }
        }
    }
}

enum Audio {
    static func configureSession() {
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? s.setActive(true)
    }
}

/// Tap sound ("popue.mp3").
final class SoundPlayer {
    static let shared = SoundPlayer()
    var enabled = true
    private var players: [AVAudioPlayer] = []

    func play() {
        guard enabled else { return }
        guard let url = Bundle.main.url(forResource: "popue", withExtension: "mp3") else { return }
        Audio.configureSession()
        players.removeAll { !$0.isPlaying }
        if let p = try? AVAudioPlayer(contentsOf: url) {
            p.volume = 1.0
            p.prepareToPlay()
            p.play()
            players.append(p)
        }
    }
}

/// Calm looped background music.
final class MusicPlayer {
    static let shared = MusicPlayer()
    private var player: AVAudioPlayer?
    private var baseVolume: Float = 0.35

    func start() {
        if player == nil, let url = Bundle.main.url(forResource: "bgm", withExtension: "mp3") {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.numberOfLoops = -1
            player?.volume = baseVolume
            player?.prepareToPlay()
        }
        if player?.isPlaying == false { player?.play() }
    }

    func stop() { player?.pause() }

    func setVolume(_ v: Float, fade: TimeInterval = 1.0) {
        baseVolume = v
        player?.setVolume(v, fadeDuration: fade)
    }
}
