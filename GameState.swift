import Foundation
import SwiftUI

enum Brand {
    static let game = "Pocket Yumi"
    static let girl = "Юми"
}

// MARK: - Rates (per second)

enum Rates {
    static let satiety = 1.0 / 10800.0   // empty in 3h
    static let energy = 1.0 / 21600.0    // empty in 6h
    static let hygiene = 1.0 / 14400.0   // empty in 4h
    static let fun = 1.0 / 9000.0        // empty in 2.5h
    static let sleepGain = 1.0 / 180.0   // full sleep takes 3 min
}

// MARK: - Catalog

enum ItemKind: String, CaseIterable, Identifiable {
    case food, outfit, accessory, background
    var id: String { rawValue }
    var title: String {
        switch self {
        case .food: return "Еда"
        case .outfit: return "Одежда"
        case .accessory: return "Аксессуары"
        case .background: return "Комната"
        }
    }
}

struct Item: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String      // used only for non-food items
    let price: Int
    let kind: ItemKind
    var food: Double = 0
    var fun: Double = 0
}

enum Catalog {
    static let items: [Item] = [
        Item(id: "food_rice", name: "Онигири", emoji: "", price: 0, kind: .food, food: 0.12),
        Item(id: "food_cornet", name: "Шоколадный корнет", emoji: "", price: 10, kind: .food, food: 0.30, fun: 0.10),
        Item(id: "food_ramune", name: "Рамунэ", emoji: "", price: 8, kind: .food, food: 0.15, fun: 0.10),
        Item(id: "food_donut", name: "Пончик", emoji: "", price: 12, kind: .food, food: 0.25, fun: 0.15),
        Item(id: "food_pizza", name: "Пицца", emoji: "", price: 18, kind: .food, food: 0.50, fun: 0.05),
        Item(id: "food_cake", name: "Тортик", emoji: "", price: 25, kind: .food, food: 0.35, fun: 0.25),

        Item(id: "outfit_school", name: "Школьная форма", emoji: "🎒", price: 0, kind: .outfit),
        Item(id: "outfit_sport", name: "Спортивка", emoji: "🏃", price: 100, kind: .outfit),
        Item(id: "outfit_sailor", name: "Летняя матроска", emoji: "⚓️", price: 180, kind: .outfit),
        Item(id: "outfit_pajama", name: "Пижама", emoji: "🌙", price: 150, kind: .outfit),
        Item(id: "outfit_hoodie", name: "Худи", emoji: "🧥", price: 200, kind: .outfit),
        Item(id: "outfit_dress", name: "Жёлтое платье", emoji: "👗", price: 220, kind: .outfit),
        Item(id: "outfit_yukata", name: "Юката", emoji: "🎐", price: 260, kind: .outfit),
        Item(id: "outfit_witch", name: "Костюм ведьмочки", emoji: "🔮", price: 300, kind: .outfit),

        Item(id: "acc_bow", name: "Бантик", emoji: "🎀", price: 50, kind: .accessory),
        Item(id: "acc_star", name: "Звёздочка-заколка", emoji: "⭐️", price: 60, kind: .accessory),
        Item(id: "acc_glasses", name: "Очки", emoji: "👓", price: 70, kind: .accessory),
        Item(id: "acc_headphones", name: "Наушники", emoji: "🎧", price: 80, kind: .accessory),
        Item(id: "acc_flower", name: "Цветок", emoji: "🌸", price: 90, kind: .accessory),
        Item(id: "acc_scarf", name: "Шарфик", emoji: "🧣", price: 100, kind: .accessory),
        Item(id: "acc_backpack", name: "Рюкзачок", emoji: "🎒", price: 110, kind: .accessory),
        Item(id: "acc_catears", name: "Кошачьи ушки", emoji: "🐱", price: 120, kind: .accessory),
        Item(id: "acc_witchhat", name: "Шляпа ведьмы", emoji: "🧙‍♀️", price: 200, kind: .accessory),
        Item(id: "acc_crown", name: "Корона", emoji: "👑", price: 250, kind: .accessory),

        Item(id: "bg_pink", name: "Розовая комната", emoji: "🌷", price: 0, kind: .background),
        Item(id: "bg_mint", name: "Мятная комната", emoji: "🍃", price: 150, kind: .background),
        Item(id: "bg_sunset", name: "Закатная комната", emoji: "🌇", price: 150, kind: .background),
        Item(id: "bg_night", name: "Ночная комната", emoji: "🌌", price: 180, kind: .background)
    ]

    static func items(of kind: ItemKind) -> [Item] { items.filter { $0.kind == kind } }
}

// MARK: - Save data

struct SaveData: Codable {
    var satiety: Double
    var energy: Double
    var hygiene: Double
    var fun: Double
    var coins: Int
    var isSleeping: Bool
    var inventory: [String: Int]
    var owned: [String]
    var outfit: String
    var accessories: [String]
    var background: String
    var musicOn: Bool
    var sfxOn: Bool
    var notifOn: Bool
    var lastSave: Date
}

// MARK: - Game state

final class GameState: ObservableObject {
    @Published var satiety = 0.85
    @Published var energy = 0.85
    @Published var hygiene = 0.85
    @Published var fun = 0.85
    @Published var coins = 60
    @Published var isSleeping = false
    @Published var inventory: [String: Int] = ["food_cornet": 1]
    @Published var owned: Set<String> = ["outfit_school", "bg_pink"]
    @Published var outfit = "outfit_school"
    @Published var accessories: Set<String> = []
    @Published var background = "bg_pink"
    @Published var musicOn = true
    @Published var sfxOn = true
    @Published var notifOn = true

    private var lastTick = Date()
    private var timer: Timer?
    private let saveKey = "pk.save.v2"
    private var saveCounter = 0

    init() {
        load()
        Notifier.requestPermission()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    var mood: Mood {
        if isSleeping { return .sleeping }
        return min(satiety, energy, hygiene, fun) < 0.2 ? .sad : .normal
    }

    var statusLine: String {
        if isSleeping { return "Zzz... 💤" }
        if satiety < 0.2 { return "Кушать хочу... 🍙" }
        if energy < 0.2 { return "Так хочется спать... 😴" }
        if hygiene < 0.2 { return "Я вся грязная... 🫧" }
        if fun < 0.2 { return "Скучно... Давай поиграем? 🎮" }
        return "Потыкай в меня! 😸"
    }

    // MARK: Time

    func becameActive() { tick() }

    private func tick() {
        let now = Date()
        let dt = now.timeIntervalSince(lastTick)
        lastTick = now
        advance(dt)
        saveCounter += 1
        if saveCounter % 15 == 0 { save() }
    }

    private func advance(_ dt: TimeInterval) {
        guard dt > 0 else { return }
        var rest = dt
        if isSleeping {
            let need = max(0, (1 - energy) / Rates.sleepGain)
            let slept = min(rest, need)
            energy = min(1, energy + Rates.sleepGain * slept)
            satiety -= Rates.satiety * 0.4 * slept
            hygiene -= Rates.hygiene * 0.4 * slept
            fun -= Rates.fun * 0.4 * slept
            rest -= slept
            if energy >= 0.999 {
                energy = 1
                isSleeping = false
            }
        }
        if rest > 0 && !isSleeping {
            energy -= Rates.energy * rest
            satiety -= Rates.satiety * rest
            hygiene -= Rates.hygiene * rest
            fun -= Rates.fun * rest
        }
        clamp()
    }

    private func clamp() {
        satiety = min(1, max(0, satiety))
        energy = min(1, max(0, energy))
        hygiene = min(1, max(0, hygiene))
        fun = min(1, max(0, fun))
    }

    // MARK: Actions

    func feed(_ item: Item) -> Bool {
        guard !isSleeping, satiety < 0.97 else { return false }
        if item.price > 0 {
            guard (inventory[item.id] ?? 0) > 0 else { return false }
            inventory[item.id] = (inventory[item.id] ?? 1) - 1
        }
        satiety = min(1, satiety + item.food)
        fun = min(1, fun + item.fun)
        save()
        return true
    }

    func wash() -> Bool {
        guard !isSleeping, hygiene < 0.97 else { return false }
        hygiene = min(1, hygiene + 0.6)
        save()
        return true
    }

    func setSleeping(_ on: Bool) -> Bool {
        if on {
            guard energy < 0.95 else { return false }
            isSleeping = true
        } else {
            isSleeping = false
        }
        save()
        return true
    }

    func finishGame(coins reward: Int) {
        coins += reward
        fun = min(1, fun + 0.3)
        energy = max(0, energy - 0.08)
        satiety = max(0, satiety - 0.05)
        save()
    }

    func buy(_ item: Item) {
        guard coins >= item.price else { return }
        coins -= item.price
        if item.kind == .food {
            inventory[item.id] = (inventory[item.id] ?? 0) + 1
        } else {
            owned.insert(item.id)
        }
        save()
    }

    func equip(_ item: Item) {
        guard owned.contains(item.id) else { return }
        switch item.kind {
        case .outfit: outfit = item.id
        case .background: background = item.id
        case .accessory:
            if accessories.contains(item.id) { accessories.remove(item.id) } else { accessories.insert(item.id) }
        case .food: break
        }
        save()
    }

    // MARK: Persistence

    func save() {
        let s = SaveData(satiety: satiety, energy: energy, hygiene: hygiene, fun: fun,
                         coins: coins, isSleeping: isSleeping, inventory: inventory,
                         owned: Array(owned), outfit: outfit, accessories: Array(accessories),
                         background: background, musicOn: musicOn, sfxOn: sfxOn, notifOn: notifOn,
                         lastSave: Date())
        if let d = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(d, forKey: saveKey)
        }
    }

    private func load() {
        guard let d = UserDefaults.standard.data(forKey: saveKey),
              let s = try? JSONDecoder().decode(SaveData.self, from: d) else { return }
        satiety = s.satiety
        energy = s.energy
        hygiene = s.hygiene
        fun = s.fun
        coins = s.coins
        isSleeping = s.isSleeping
        inventory = s.inventory
        owned = Set(s.owned)
        outfit = s.outfit
        accessories = Set(s.accessories)
        background = s.background
        musicOn = s.musicOn
        sfxOn = s.sfxOn
        notifOn = s.notifOn
        lastTick = s.lastSave
        tick()
    }
}
