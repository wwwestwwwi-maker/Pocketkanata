import SwiftUI

@main
struct PocketKonataApp: App {
    @StateObject private var game = GameState()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(game)
                .preferredColorScheme(.light)
                .onChange(of: phase) { newPhase in
                    switch newPhase {
                    case .active:
                        Notifier.cancelAll()
                        game.becameActive()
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
