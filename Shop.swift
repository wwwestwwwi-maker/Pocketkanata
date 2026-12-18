import SwiftUI

// MARK: - Feed

struct FeedView: View {
    @EnvironmentObject var game: GameState
    let onPick: (Item) -> Void
    let onClose: () -> Void

    private var available: [Item] {
        Catalog.items(of: .food).filter { $0.price == 0 || (game.inventory[$0.id] ?? 0) > 0 }
    }

    var body: some View {
        NavigationView {
            List {
                ForEach(available) { item in
                    Button(action: { onPick(item) }) {
                        HStack(spacing: 14) {
                            Text(item.emoji).font(.system(size: 36))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.headline)
                                Text("Сытость +\(Int(item.food * 100))%").font(.caption).foregroundColor(.secondary)
                            }
                            Spacer()
                            if item.price > 0 {
                                Text("×\(game.inventory[item.id] ?? 0)").font(.headline)
                            } else {
                                Text("∞").font(.headline)
                            }
                        }
                    }
                }
                Section(footer: Text("Больше еды можно купить в магазине за монеты из мини-игр.")) {
                    EmptyView()
                }
            }
            .navigationTitle("Покормить")
            .navigationBarItems(trailing: Button("Закрыть", action: onClose))
        }
        .navigationViewStyle(.stack)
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
        NavigationView {
            VStack(spacing: 0) {
                Picker("Раздел", selection: $tab) {
                    ForEach(ItemKind.allCases) { k in
                        Text(k.title).tag(k)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                List {
                    ForEach(shown) { item in
                        row(item)
                    }
                }
            }
            .navigationTitle("Магазин  🪙 \(game.coins)")
            .navigationBarItems(trailing: Button("Закрыть", action: onClose))
        }
        .navigationViewStyle(.stack)
    }

    @ViewBuilder
    private func row(_ item: Item) -> some View {
        HStack(spacing: 14) {
            Text(item.emoji).font(.system(size: 34))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.headline)
                if item.kind == .food {
                    Text("В запасе: \(game.inventory[item.id] ?? 0)").font(.caption).foregroundColor(.secondary)
                }
            }
            Spacer()
            if item.kind == .food || !game.owned.contains(item.id) {
                Button(action: { game.buy(item) }) {
                    Text("🪙 \(item.price)")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(game.coins >= item.price ? Color.pink : Color.gray.opacity(0.4))
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(game.coins < item.price)
            } else {
                Button(action: { game.equip(item) }) {
                    Text(isEquipped(item) ? "Надето ✓" : "Надеть")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(isEquipped(item) ? Color.green : Color.blue)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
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
