import SwiftUI

struct ContentView: View {
    @EnvironmentObject var game: GameState
    @StateObject private var home = HomeScene()

    @State private var sheet: SheetKind?
    @State private var activeGame: MiniGame?
    @State private var speech = "Привет! Потыкай в меня 😸"
    @State private var speechToken = 0
    @State private var fade: Double = 0
    @State private var busy = false

    enum SheetKind: String, Identifiable {
        case feed, shop, games, settings
        var id: String { rawValue }
    }

    private let tapLines = ["Попю~!", "Хи-хи!", "Ня?", "Не щекочи!", "Давай поиграем!", "Хочу тортик 🍰", "Ещё-ещё!", "Мне нравится 😸"]

    var body: some View {
        ZStack {
            Color(red: 1, green: 0.9, blue: 0.95).ignoresSafeArea()
            HomeSceneView(home: home, onTap: handleTap).ignoresSafeArea()

            VStack(spacing: 10) {
                topBar
                statsPanel
                speechBubble
                Spacer()
                dock
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 6)

            Color(red: 1, green: 0.86, blue: 0.93)
                .ignoresSafeArea()
                .opacity(fade)
                .allowsHitTesting(fade > 0.01)
        }
        .sheet(item: $sheet) { kind in
            switch kind {
            case .feed:
                FeedView(onPick: feed, onClose: { sheet = nil }).environmentObject(game)
            case .shop:
                ShopView(onClose: { sheet = nil }).environmentObject(game)
            case .games:
                GamesMenuView(onPick: startGame, onClose: { sheet = nil })
            case .settings:
                SettingsView(onClose: { sheet = nil }).environmentObject(game)
            }
        }
        .fullScreenCover(item: $activeGame) { g in
            GameHost(kind: g, onFinish: { coins in finishGame(coins) }, onClose: { activeGame = nil })
        }
        .onAppear { syncScene() }
        .onChange(of: game.isSleeping) { on in
            if on {
                go(.bedroom) { home.setSleeping(true) }
                MusicPlayer.shared.setVolume(0.18)
            } else {
                go(.living) { home.setSleeping(false) }
                MusicPlayer.shared.setVolume(0.35)
                say("Доброе утро! ☀️")
            }
        }
        .onChange(of: game.mood) { home.character.setMood($0) }
        .onChange(of: game.outfit) { home.character.applyOutfit($0) }
        .onChange(of: game.accessories) { home.character.setAccessories($0) }
        .onChange(of: game.background) { home.setTheme($0) }
        .onChange(of: game.musicOn) { on in
            if on { MusicPlayer.shared.start() } else { MusicPlayer.shared.stop() }
        }
        .onChange(of: game.sfxOn) { SoundPlayer.shared.enabled = $0 }
        .onChange(of: game.notifOn) { _ in game.save() }
    }

    // MARK: Pieces

    private var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "heart.fill").foregroundColor(Theme.pink)
                Text(Brand.girl)
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.ink)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .glass(18)
            Spacer()
            HUDChip(symbol: "star.circle.fill", text: "\(game.coins)")
            Button(action: { sheet = .settings }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Theme.ink)
                    .frame(width: 38, height: 38)
                    .glass(19)
            }
            .buttonStyle(PressStyle())
        }
        .padding(.top, 4)
    }

    private var statsPanel: some View {
        HStack(spacing: 0) {
            StatRing(symbol: "fork.knife", value: game.satiety, color: .orange).frame(maxWidth: .infinity)
            StatRing(symbol: "moon.zzz.fill", value: game.energy, color: .blue).frame(maxWidth: .infinity)
            StatRing(symbol: "drop.fill", value: game.hygiene, color: .teal).frame(maxWidth: .infinity)
            StatRing(symbol: "face.smiling.fill", value: game.fun, color: Theme.pink).frame(maxWidth: .infinity)
        }
        .padding(.vertical, 10)
        .glass(26)
    }

    private var speechBubble: some View {
        Text(speech)
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18).padding(.vertical, 9)
            .glass(20)
    }

    private var dock: some View {
        HStack(spacing: 4) {
            DockButton(symbol: "fork.knife", title: "Кормить", colors: [.orange, Color(red: 1, green: 0.5, blue: 0.3)]) { feedTapped() }
            DockButton(symbol: "drop.fill", title: "Мыть", colors: [.cyan, .blue]) { wash() }
            DockButton(symbol: game.isSleeping ? "sun.max.fill" : "moon.zzz.fill",
                       title: game.isSleeping ? "Будить" : "Спать",
                       colors: [Theme.lav, Color(red: 0.4, green: 0.35, blue: 0.85)]) { sleepTapped() }
            DockButton(symbol: "gamecontroller.fill", title: "Играть", colors: [Theme.pink, Color(red: 0.9, green: 0.25, blue: 0.5)]) { play() }
            DockButton(symbol: "bag.fill", title: "Магазин", colors: [.green, .mint]) { sheet = .shop }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .glass(30)
        .opacity(busy ? 0.55 : 1)
        .allowsHitTesting(!busy)
    }

    // MARK: Transitions

    private func go(_ place: Place, mid: (() -> Void)? = nil) {
        withAnimation(.easeIn(duration: 0.3)) { fade = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            home.setPlace(place)
            mid?()
            withAnimation(.easeOut(duration: 0.4)) { fade = 0 }
        }
    }

    private func syncScene() {
        home.setTheme(game.background)
        home.character.applyOutfit(game.outfit)
        home.character.setAccessories(game.accessories)
        home.character.setMood(game.mood)
        SoundPlayer.shared.enabled = game.sfxOn
        if game.musicOn { MusicPlayer.shared.start() }
        if game.isSleeping {
            home.setPlace(.bedroom)
            home.setSleeping(true)
            MusicPlayer.shared.setVolume(0.18, fade: 0)
        }
        speech = game.statusLine
    }

    // MARK: Logic

    private func say(_ text: String) {
        speech = text
        speechToken += 1
        let token = speechToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            if speechToken == token { speech = game.statusLine }
        }
    }

    private func handleTap() {
        SoundPlayer.shared.play()
        if game.isSleeping {
            _ = game.setSleeping(false)
            say("Ещё пять минуточек... 🥱")
            return
        }
        home.character.tap()
        say(tapLines.randomElement() ?? "Попю~!")
    }

    private func feedTapped() {
        if game.isSleeping { say("Тсс... она спит 💤"); return }
        sheet = .feed
    }

    private func feed(_ item: Item) {
        sheet = nil
        if game.isSleeping { say("Тсс... она спит 💤"); return }
        guard game.feed(item) else { say("Не хочу, я не голодная!"); return }
        busy = true
        go(.kitchen) {
            home.beginMeal(PropKind.forItem(item.id)) {
                say("Ням-ням! Вкуснотища 😋")
                go(.living) { busy = false }
            }
        }
    }

    private func wash() {
        if game.isSleeping { say("Тсс... она спит 💤"); return }
        if game.wash() {
            home.character.wash()
            say("Буль-буль! 🫧")
        } else {
            say("Я и так чистая!")
        }
    }

    private func sleepTapped() {
        if game.isSleeping {
            _ = game.setSleeping(false)
        } else if game.setSleeping(true) {
            say("Спокойной ночи... 😴")
        } else {
            say("Ещё не хочу спать!")
        }
    }

    private func play() {
        if game.isSleeping { say("Тсс... она спит 💤"); return }
        if game.energy < 0.1 { say("Я слишком устала... 😴"); return }
        sheet = .games
    }

    private func startGame(_ g: MiniGame) {
        sheet = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { activeGame = g }
    }

    private func finishGame(_ coins: Int) {
        activeGame = nil
        game.finishGame(coins: coins)
        home.character.celebrate()
        say("Ура! +\(coins) монет ⭐️")
    }
}
