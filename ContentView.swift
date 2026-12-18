import SwiftUI

struct ContentView: View {
    @EnvironmentObject var game: GameState
    @StateObject private var konata = KonataScene()

    @State private var sheet: SheetKind?
    @State private var activeGame: MiniGame?
    @State private var speech = "Привет! Потыкай в меня 😸"
    @State private var speechToken = 0

    enum SheetKind: String, Identifiable {
        case feed, shop, games
        var id: String { rawValue }
    }

    private let tapLines = ["Попю~!", "Хи-хи!", "Ня?", "Не щекочи!", "Давай поиграем!", "Пора за корнетом 🥐", "Ещё-ещё!", "Мне нравится 😸"]

    var body: some View {
        ZStack {
            BackgroundView(id: game.background).ignoresSafeArea()
            KonataSceneView(konata: konata, onTap: handleTap).ignoresSafeArea()
            if game.isSleeping {
                Color.black.opacity(0.4).ignoresSafeArea().allowsHitTesting(false)
            }
            VStack(spacing: 10) {
                topBar
                statsPanel
                speechBubble
                Spacer()
                actionBar
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)
        }
        .animation(.easeInOut(duration: 0.5), value: game.isSleeping)
        .sheet(item: $sheet) { kind in
            switch kind {
            case .feed:
                FeedView(onPick: feed, onClose: { sheet = nil }).environmentObject(game)
            case .shop:
                ShopView(onClose: { sheet = nil }).environmentObject(game)
            case .games:
                GamesMenuView(onPick: startGame, onClose: { sheet = nil })
            }
        }
        .fullScreenCover(item: $activeGame) { g in
            GameHost(game: g,
                     onFinish: { coins in finishGame(coins) },
                     onClose: { activeGame = nil })
        }
        .onAppear { syncScene() }
        .onChange(of: game.isSleeping) { on in
            konata.setSleeping(on)
            if !on { say("Доброе утро! ☀️") }
        }
        .onChange(of: game.mood) { konata.setMood($0) }
        .onChange(of: game.outfit) { konata.applyOutfit($0) }
        .onChange(of: game.accessories) { konata.setAccessories($0) }
    }

    // MARK: Pieces

    private var topBar: some View {
        HStack {
            Text("Pocket ★ Konata")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundColor(Color(red: 0.9, green: 0.2, blue: 0.45))
            Spacer()
            Text("🪙 \(game.coins)")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.85))
                .clipShape(Capsule())
        }
        .padding(.top, 4)
    }

    private var statsPanel: some View {
        HStack(spacing: 12) {
            StatBar(icon: "🍙", value: game.satiety, color: .orange)
            StatBar(icon: "😴", value: game.energy, color: .blue)
            StatBar(icon: "🫧", value: game.hygiene, color: .teal)
            StatBar(icon: "🎮", value: game.fun, color: .pink)
        }
        .padding(10)
        .background(Color.white.opacity(0.7))
        .cornerRadius(16)
    }

    private var speechBubble: some View {
        Text(speech)
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.9))
            .cornerRadius(18)
    }

    private var actionBar: some View {
        HStack(spacing: 8) {
            ActionButton(emoji: "🍙", title: "Кормить") { sheet = .feed }
            ActionButton(emoji: "🛁", title: "Мыть") { wash() }
            ActionButton(emoji: game.isSleeping ? "☀️" : "🛏️", title: game.isSleeping ? "Будить" : "Спать") { sleepTapped() }
            ActionButton(emoji: "🎮", title: "Играть") { play() }
            ActionButton(emoji: "🛍️", title: "Магазин") { sheet = .shop }
        }
    }

    // MARK: Logic

    private func syncScene() {
        konata.applyOutfit(game.outfit)
        konata.setAccessories(game.accessories)
        konata.setMood(game.mood)
        if game.isSleeping { konata.setSleeping(true) }
        speech = game.statusLine
    }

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
            konata.tap()
            return
        }
        konata.tap()
        say(tapLines.randomElement() ?? "Попю~!")
    }

    private func feed(_ item: Item) {
        sheet = nil
        if game.isSleeping { say("Тсс... она спит 💤"); return }
        if game.feed(item) {
            konata.eat(emoji: item.emoji)
            say("Ням-ням! \(item.emoji)")
        } else {
            say("Не хочу, я не голодная!")
        }
    }

    private func wash() {
        if game.isSleeping { say("Тсс... она спит 💤"); return }
        if game.wash() {
            konata.wash()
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
        konata.celebrate()
        say("Ура! +\(coins) 🪙")
    }
}

// MARK: - Small views

struct StatBar: View {
    let icon: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(icon).font(.system(size: 20))
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.25))
                    Capsule()
                        .fill(value < 0.2 ? Color.red : color)
                        .frame(width: g.size.width * CGFloat(max(0.03, value)))
                }
            }
            .frame(height: 9)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ActionButton: View {
    let emoji: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(emoji).font(.system(size: 28))
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                LinearGradient(colors: [Color(red: 1.0, green: 0.45, blue: 0.62), Color(red: 0.9, green: 0.25, blue: 0.5)],
                               startPoint: .top, endPoint: .bottom)
            )
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.15), radius: 3, y: 2)
        }
    }
}
