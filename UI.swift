import SwiftUI

enum Theme {
    static let pink = Color(red: 1.0, green: 0.42, blue: 0.64)
    static let lav = Color(red: 0.62, green: 0.50, blue: 0.96)
    static let ink = Color(red: 0.27, green: 0.16, blue: 0.40)
    static let gold = Color(red: 1.0, green: 0.78, blue: 0.2)
    static let gameBackground = LinearGradient(
        colors: [Color(red: 1.0, green: 0.82, blue: 0.92), Color(red: 0.78, green: 0.82, blue: 1.0)],
        startPoint: .top, endPoint: .bottom)
}

extension View {
    func glass(_ radius: CGFloat = 22) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(Color.white.opacity(0.6), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.12), radius: 10, y: 4)
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - HUD pieces

struct StatRing: View {
    let symbol: String
    let value: Double
    let color: Color
    @State private var pulse = false

    private var low: Bool { value < 0.2 }

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.55), lineWidth: 6)
            Circle()
                .trim(from: 0, to: CGFloat(max(0.03, value)))
                .stroke(low ? Color.red : color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(low ? Color.red : color)
        }
        .frame(width: 50, height: 50)
        .scaleEffect(low && pulse ? 1.1 : 1)
        .animation(low ? Animation.easeInOut(duration: 0.7).repeatForever(autoreverses: true) : Animation.default, value: pulse)
        .onAppear { pulse = true }
    }
}

struct DockButton: View {
    let symbol: String
    let title: String
    let colors: [Color]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                        .frame(width: 54, height: 54)
                        .shadow(color: colors[0].opacity(0.5), radius: 6, y: 3)
                    Image(systemName: symbol)
                        .font(.system(size: 23, weight: .bold))
                        .foregroundColor(.white)
                }
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressStyle())
    }
}

struct HUDChip: View {
    let symbol: String
    let text: String
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).foregroundColor(Theme.gold)
            Text(text).foregroundColor(Theme.ink)
        }
        .font(.system(size: 17, weight: .heavy, design: .rounded))
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .glass(18)
    }
}

struct CloseButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 16, weight: .heavy))
                .foregroundColor(Theme.ink)
                .frame(width: 40, height: 40)
                .glass(20)
        }
        .buttonStyle(PressStyle())
    }
}

struct InfoCard: View {
    let title: String
    let text: String
    let button: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text(title).font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundColor(Theme.ink)
            Text(text).font(.system(size: 16, weight: .medium, design: .rounded))
                .multilineTextAlignment(.center).foregroundColor(Theme.ink.opacity(0.8))
            BigButton(title: button, action: action)
        }
        .padding(26)
        .frame(maxWidth: 320)
        .glass(30)
    }
}

struct ResultCard: View {
    let title: String
    let subtitle: String
    let coins: Int
    let onClaim: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundColor(Theme.ink)
            Text(subtitle).font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundColor(Theme.ink.opacity(0.8))
            HStack(spacing: 8) {
                Image(systemName: "star.circle.fill").foregroundColor(Theme.gold)
                Text("+\(coins)")
            }
            .font(.system(size: 44, weight: .heavy, design: .rounded))
            .foregroundColor(Theme.ink)
            BigButton(title: "Забрать монеты", action: onClaim)
        }
        .padding(28)
        .frame(maxWidth: 320)
        .glass(30)
    }
}

struct BigButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 13)
                .background(LinearGradient(colors: [Theme.pink, Theme.lav], startPoint: .leading, endPoint: .trailing))
                .clipShape(Capsule())
                .shadow(color: Theme.pink.opacity(0.4), radius: 8, y: 4)
        }
        .buttonStyle(PressStyle())
    }
}

struct SheetBackground: View {
    var body: some View {
        LinearGradient(colors: [Color(red: 1.0, green: 0.94, blue: 0.97), Color(red: 0.93, green: 0.92, blue: 1.0)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

// MARK: - Feed

struct FeedView: View {
    @EnvironmentObject var game: GameState
    let onPick: (Item) -> Void
    let onClose: () -> Void

    private var available: [Item] {
        Catalog.items(of: .food).filter { $0.price == 0 || (game.inventory[$0.id] ?? 0) > 0 }
    }

    var body: some View {
        ZStack {
            SheetBackground()
            VStack(spacing: 14) {
                HStack {
                    Text("Покормить \(Brand.girl)")
                        .font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundColor(Theme.ink)
                    Spacer()
                    CloseButton(action: onClose)
                }
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(available) { item in
                            Button(action: { onPick(item) }) {
                                VStack(spacing: 8) {
                                    PropIcon(kind: PropKind.forItem(item.id), size: 92)
                                    Text(item.name)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundColor(Theme.ink)
                                        .lineLimit(1).minimumScaleFactor(0.7)
                                    Text(item.price == 0 ? "Бесконечно" : "В запасе: \(game.inventory[item.id] ?? 0)")
                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                        .foregroundColor(Theme.ink.opacity(0.6))
                                    Text("Сытость +\(Int(item.food * 100))%")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundColor(Theme.pink)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(12)
                                .glass(22)
                            }
                            .buttonStyle(PressStyle())
                        }
                    }
                    Text("Больше еды можно купить в магазине за монеты из мини-игр.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(Theme.ink.opacity(0.6))
                        .padding(.top, 8)
                }
            }
            .padding(18)
        }
    }
}

// MARK: - Shop

struct ShopView: View {
    @EnvironmentObject var game: GameState
    let onClose: () -> Void
    @State private var tab: ItemKind = .food

    private var shown: [Item] {
        Catalog.items(of: tab).filter { tab != .food || $0.price > 0 }
    }

    var body: some View {
        ZStack {
            SheetBackground()
            VStack(spacing: 12) {
                HStack {
                    Text("Магазин")
                        .font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundColor(Theme.ink)
                    Spacer()
                    HUDChip(symbol: "star.circle.fill", text: "\(game.coins)")
                    CloseButton(action: onClose)
                }
                Picker("Раздел", selection: $tab) {
                    ForEach(ItemKind.allCases) { k in Text(k.title).tag(k) }
                }
                .pickerStyle(.segmented)
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(shown) { item in card(item) }
                    }
                    .padding(.bottom, 20)
                }
            }
            .padding(18)
        }
    }

    private func card(_ item: Item) -> some View {
        VStack(spacing: 8) {
            if item.kind == .food {
                PropIcon(kind: PropKind.forItem(item.id), size: 84)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(LinearGradient(colors: [Color(red: 1, green: 0.9, blue: 0.95), Color(red: 0.9, green: 0.88, blue: 1)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    Text(item.emoji).font(.system(size: 42))
                }
                .frame(width: 84, height: 84)
            }
            Text(item.name)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
            if item.kind == .food {
                Text("В запасе: \(game.inventory[item.id] ?? 0)")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.ink.opacity(0.6))
            }
            action(item)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .glass(22)
    }

    @ViewBuilder
    private func action(_ item: Item) -> some View {
        if item.kind == .food || !game.owned.contains(item.id) {
            Button(action: { game.buy(item) }) {
                HStack(spacing: 5) {
                    Image(systemName: "star.circle.fill")
                    Text("\(item.price)")
                }
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 16).padding(.vertical, 7)
                .background(game.coins >= item.price ? Theme.pink : Color.gray.opacity(0.5))
                .clipShape(Capsule())
            }
            .buttonStyle(PressStyle())
            .disabled(game.coins < item.price)
        } else {
            let on = isEquipped(item)
            Button(action: { game.equip(item) }) {
                Text(on ? "Надето ✓" : "Надеть")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .background(on ? Color.green : Theme.lav)
                    .clipShape(Capsule())
            }
            .buttonStyle(PressStyle())
        }
    }

    private func isEquipped(_ item: Item) -> Bool {
        switch item.kind {
        case .outfit: return game.outfit == item.id
        case .background: return game.background == item.id
        case .accessory: return game.accessories.contains(item.id)
        case .food: return false
        }
    }
}

// MARK: - Games menu

struct GamesMenuView: View {
    let onPick: (MiniGame) -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            SheetBackground()
            VStack(spacing: 12) {
                HStack {
                    Text("Мини-игры")
                        .font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundColor(Theme.ink)
                    Spacer()
                    CloseButton(action: onClose)
                }
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(MiniGame.allCases) { g in
                            Button(action: { onPick(g) }) {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle()
                                            .fill(LinearGradient(colors: [Theme.pink, Theme.lav], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 56, height: 56)
                                        Image(systemName: g.symbol)
                                            .font(.system(size: 24, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(g.title)
                                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                                            .foregroundColor(Theme.ink)
                                        Text(g.info)
                                            .font(.system(size: 13, weight: .medium, design: .rounded))
                                            .foregroundColor(Theme.ink.opacity(0.65))
                                            .multilineTextAlignment(.leading)
                                    }
                                    Spacer()
                                }
                                .padding(14)
                                .glass(22)
                            }
                            .buttonStyle(PressStyle())
                        }
                    }
                }
            }
            .padding(18)
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var game: GameState
    let onClose: () -> Void
    @State private var status = "…"

    var body: some View {
        ZStack {
            SheetBackground()
            VStack(spacing: 14) {
                HStack {
                    Text("Настройки")
                        .font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundColor(Theme.ink)
                    Spacer()
                    CloseButton(action: onClose)
                }
                VStack(spacing: 0) {
                    toggleRow("music.note", "Фоновая музыка", $game.musicOn)
                    Divider()
                    toggleRow("speaker.wave.2.fill", "Звук при нажатии", $game.sfxOn)
                    Divider()
                    toggleRow("bell.fill", "Уведомления", $game.notifOn)
                }
                .padding(.horizontal, 16)
                .glass(22)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Уведомления iOS: \(status)")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(Theme.ink)
                    HStack(spacing: 10) {
                        BigButton(title: "Проверка") {
                            Notifier.sendTest()
                        }
                        BigButton(title: "Настройки iOS") {
                            Notifier.openSystemSettings()
                        }
                    }
                    Text("Нажми «Проверка» и сверни приложение: через 5 секунд придёт тестовое уведомление. Если не пришло, разреши уведомления в настройках iOS.")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(Theme.ink.opacity(0.6))
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glass(22)
                Spacer()
            }
            .padding(18)
        }
        .onAppear { Notifier.status { status = $0 } }
    }

    private func toggleRow(_ symbol: String, _ title: String, _ binding: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundColor(Theme.pink).frame(width: 26)
            Toggle(title, isOn: binding)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(Theme.ink)
                .tint(Theme.pink)
        }
        .padding(.vertical, 12)
    }
}
