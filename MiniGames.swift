import SwiftUI

enum MiniGame: String, Identifiable, CaseIterable {
    case catchFood, stars, memory
    var id: String { rawValue }

    var title: String {
        switch self {
        case .catchFood: return "Лови еду"
        case .stars: return "Звёздный тап"
        case .memory: return "Память"
        }
    }
    var emoji: String {
        switch self {
        case .catchFood: return "🧺"
        case .stars: return "⭐️"
        case .memory: return "🃏"
        }
    }
    var info: String {
        switch self {
        case .catchFood: return "Води корзинку пальцем и лови вкусняшки. Брокколи не лови!"
        case .stars: return "Тапай по звёздочкам, пока они не исчезли. Бомбы обходи!"
        case .memory: return "Найди все пары карточек за минимум ходов."
        }
    }
}

// MARK: - Menu

struct GamesMenuView: View {
    let onPick: (MiniGame) -> Void
    let onClose: () -> Void

    var body: some View {
        NavigationView {
            List {
                ForEach(MiniGame.allCases) { g in
                    Button(action: { onPick(g) }) {
                        HStack(spacing: 14) {
                            Text(g.emoji).font(.system(size: 40))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(g.title).font(.headline)
                                Text(g.info).font(.caption).foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Мини-игры")
            .navigationBarItems(trailing: Button("Закрыть", action: onClose))
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Host

struct GameHost: View {
    let game: MiniGame
    let onFinish: (Int) -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            switch game {
            case .catchFood: CatchGame(onFinish: onFinish)
            case .stars: StarsGame(onFinish: onFinish)
            case .memory: MemoryGame(onFinish: onFinish)
            }
            Button(action: onClose) {
                Text("✕")
                    .font(.title2.bold())
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.85))
                    .clipShape(Circle())
                    .foregroundColor(.black)
            }
            .padding(.top, 8)
            .padding(.trailing, 12)
        }
    }
}

struct ResultCard: View {
    let title: String
    let subtitle: String
    let coins: Int
    let onClaim: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.largeTitle.bold())
            Text(subtitle).font(.title3)
            Text("+\(coins) 🪙").font(.system(size: 44, weight: .heavy))
            Button(action: onClaim) {
                Text("Забрать монеты")
                    .font(.headline)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(Color.pink)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
        }
        .padding(28)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(radius: 12)
    }
}

private let gameBackground = LinearGradient(
    colors: [Color(red: 1.0, green: 0.85, blue: 0.92), Color(red: 0.8, green: 0.9, blue: 1.0)],
    startPoint: .top, endPoint: .bottom)

// MARK: - Catch food

struct FallItem: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    let emoji: String
    let good: Bool
    let speed: CGFloat
}

struct CatchGame: View {
    let onFinish: (Int) -> Void

    @State private var basketX: CGFloat = 200
    @State private var items: [FallItem] = []
    @State private var score = 0
    @State private var elapsed: Double = 0
    @State private var finished = false

    private let duration: Double = 30
    private let timer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()
    private var reward: Int { max(1, score / 2) }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                gameBackground.ignoresSafeArea()
                ForEach(items) { it in
                    Text(it.emoji).font(.system(size: 40)).position(x: it.x, y: it.y)
                }
                Text("🧺").font(.system(size: 64)).position(x: basketX, y: geo.size.height - 110)
                VStack {
                    HStack {
                        Text("⭐️ \(score)")
                        Spacer()
                        Text("⏱ \(max(0, Int(duration - elapsed)))")
                    }
                    .font(.title2.bold())
                    .padding(.horizontal, 20)
                    .padding(.top, 56)
                    Text("Лови еду, обходи 🥦").font(.subheadline)
                    Spacer()
                }
                if finished {
                    ResultCard(title: "Готово!", subtitle: "Очки: \(score)", coins: reward) { onFinish(reward) }
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                basketX = min(max(40, value.location.x), geo.size.width - 40)
            })
            .onReceive(timer) { _ in step(geo.size) }
        }
    }

    private func step(_ size: CGSize) {
        guard !finished, size.width > 0 else { return }
        let dt = 1.0 / 60.0
        elapsed += dt
        if elapsed >= duration {
            finished = true
            return
        }
        if Double.random(in: 0...1) < 0.045 {
            let good = Double.random(in: 0...1) > 0.25
            let emoji = good ? (["🍙", "🍰", "🥐", "🍕", "🍓"].randomElement() ?? "🍙") : "🥦"
            let boost = 1 + CGFloat(elapsed / duration) * 0.6
            items.append(FallItem(x: CGFloat.random(in: 30...(size.width - 30)), y: -30,
                                  emoji: emoji, good: good,
                                  speed: CGFloat.random(in: 160...300) * boost))
        }
        let basketY = size.height - 110
        var next: [FallItem] = []
        for var it in items {
            it.y += it.speed * CGFloat(dt)
            if abs(it.x - basketX) < 50 && abs(it.y - basketY) < 36 {
                score = max(0, score + (it.good ? 1 : -2))
                continue
            }
            if it.y < size.height + 40 { next.append(it) }
        }
        items = next
    }
}

// MARK: - Stars

struct StarTarget: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let born: Double
    let bomb: Bool
}

struct StarsGame: View {
    let onFinish: (Int) -> Void

    @State private var targets: [StarTarget] = []
    @State private var score = 0
    @State private var elapsed: Double = 0
    @State private var lastSpawn: Double = 0
    @State private var finished = false

    private let duration: Double = 25
    private let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    private var reward: Int { max(1, score) }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                gameBackground.ignoresSafeArea()
                ForEach(targets) { t in
                    Text(t.bomb ? "💣" : "⭐️")
                        .font(.system(size: 54))
                        .position(x: t.x, y: t.y)
                        .onTapGesture { hit(t) }
                }
                VStack {
                    HStack {
                        Text("⭐️ \(score)")
                        Spacer()
                        Text("⏱ \(max(0, Int(duration - elapsed)))")
                    }
                    .font(.title2.bold())
                    .padding(.horizontal, 20)
                    .padding(.top, 56)
                    Spacer()
                }
                .allowsHitTesting(false)
                if finished {
                    ResultCard(title: "Готово!", subtitle: "Звёзд: \(score)", coins: reward) { onFinish(reward) }
                }
            }
            .onReceive(timer) { _ in step(geo.size) }
        }
    }

    private func hit(_ t: StarTarget) {
        guard !finished else { return }
        score = max(0, score + (t.bomb ? -3 : 1))
        targets.removeAll { $0.id == t.id }
    }

    private func step(_ size: CGSize) {
        guard !finished, size.width > 0 else { return }
        elapsed += 0.05
        if elapsed >= duration {
            finished = true
            targets = []
            return
        }
        targets.removeAll { elapsed - $0.born > 1.3 }
        let gap = max(0.35, 0.7 - elapsed / duration * 0.3)
        if elapsed - lastSpawn > gap {
            lastSpawn = elapsed
            let bomb = Double.random(in: 0...1) < 0.2
            targets.append(StarTarget(x: CGFloat.random(in: 40...(size.width - 40)),
                                      y: CGFloat.random(in: 150...(size.height - 80)),
                                      born: elapsed, bomb: bomb))
        }
    }
}

// MARK: - Memory

struct MemoryCard: Identifiable {
    let id: Int
    let emoji: String
    var up = false
    var matched = false
}

struct MemoryGame: View {
    let onFinish: (Int) -> Void

    @State private var cards: [MemoryCard] = MemoryGame.makeCards()
    @State private var moves = 0
    @State private var locked = false
    @State private var finished = false

    private var reward: Int { max(4, 24 - moves) }

    static func makeCards() -> [MemoryCard] {
        let e = ["🌸", "⭐️", "🍙", "🎮", "🥐", "🎧", "🐱", "📚"]
        let all = (e + e).shuffled()
        var result: [MemoryCard] = []
        for (i, s) in all.enumerated() {
            result.append(MemoryCard(id: i, emoji: s))
        }
        return result
    }

    var body: some View {
        ZStack {
            gameBackground.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Ходов: \(moves)")
                    .font(.title2.bold())
                    .padding(.top, 56)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(cards.indices, id: \.self) { i in
                        cardView(cards[i])
                            .onTapGesture { flip(i) }
                    }
                }
                .padding(.horizontal, 16)
                Spacer()
            }
            if finished {
                ResultCard(title: "Все пары!", subtitle: "Ходов: \(moves)", coins: reward) { onFinish(reward) }
            }
        }
    }

    private func cardView(_ c: MemoryCard) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(c.up || c.matched ? Color.white : Color.pink)
            Text(c.up || c.matched ? c.emoji : "🌟")
                .font(.system(size: 34))
        }
        .frame(height: 78)
        .opacity(c.matched ? 0.5 : 1)
    }

    private func flip(_ i: Int) {
        guard !locked, !finished, !cards[i].up, !cards[i].matched else { return }
        cards[i].up = true
        let ups = cards.indices.filter { cards[$0].up && !cards[$0].matched }
        if ups.count == 2 {
            moves += 1
            locked = true
            let a = ups[0]
            let b = ups[1]
            if cards[a].emoji == cards[b].emoji {
                cards[a].matched = true
                cards[b].matched = true
                locked = false
                if cards.allSatisfy({ $0.matched }) { finished = true }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    cards[a].up = false
                    cards[b].up = false
                    locked = false
                }
            }
        }
    }
}
