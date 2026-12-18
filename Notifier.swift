import Foundation
import UserNotifications
import UIKit

enum Notifier {
    private static var center: UNUserNotificationCenter { UNUserNotificationCenter.current() }

    static func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func status(_ done: @escaping (String) -> Void) {
        center.getNotificationSettings { s in
            let text: String
            switch s.authorizationStatus {
            case .authorized, .provisional, .ephemeral: text = "Разрешены"
            case .denied: text = "Запрещены в настройках iOS"
            default: text = "Ещё не запрошены"
            }
            DispatchQueue.main.async { done(text) }
        }
    }

    static func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    static func cancelAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    /// Fires in a few seconds. Put the app in background to see it.
    static func sendTest() {
        requestPermission()
        add(id: "test", body: "Это тестовое уведомление: \(Brand.girl) передаёт привет! 🌸", after: 5)
    }

    static func schedule(for g: GameState) {
        center.removeAllPendingNotificationRequests()
        guard g.notifOn else { return }

        if g.isSleeping {
            let need = max(5, (1 - g.energy) / Rates.sleepGain)
            add(id: "wake", body: "\(Brand.girl) выспалась и хочет играть! ☀️", after: need)
        } else {
            let stats: [(String, Double, Double, String, String)] = [
                ("food", g.satiety, Rates.satiety,
                 "\(Brand.girl) проголодалась 🍙 Покорми её чем-нибудь вкусным!",
                 "\(Brand.girl) очень голодная 😭 Пожалуйста, покорми её!"),
                ("sleep", g.energy, Rates.energy,
                 "\(Brand.girl) хочет спать 😴 Уложи её в кроватку!",
                 "\(Brand.girl) засыпает на ходу... Уложи её спать 💤"),
                ("clean", g.hygiene, Rates.hygiene,
                 "\(Brand.girl) хочет помыться 🛁 Пора устроить пенную ванну!",
                 "\(Brand.girl) совсем неопрятная... Искупай её 🫧"),
                ("fun", g.fun, Rates.fun,
                 "\(Brand.girl) скучает 🎮 Поиграй с ней в мини-игры!",
                 "\(Brand.girl) очень скучно... Она хочет играть! 🕹️")
            ]
            for (id, value, rate, soft, hard) in stats {
                let t1 = value > 0.3 ? (value - 0.3) / rate : 900
                let t2 = value > 0.1 ? (value - 0.1) / rate : 3600
                add(id: id + "_low", body: soft, after: t1)
                add(id: id + "_crit", body: hard, after: max(t2, t1 + 1800))
            }
        }
        add(id: "miss6h", body: "\(Brand.girl) скучает по тебе 🌸 Зайди поиграть!", after: 6 * 3600)
        add(id: "miss1d", body: "\(Brand.girl) ждёт тебя уже целый день... 🥺", after: 24 * 3600)
        add(id: "miss3d", body: "\(Brand.girl) очень соскучилась! Вернись, пожалуйста 💖", after: 72 * 3600)
    }

    private static func add(id: String, body: String, after seconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = Brand.game
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(5, seconds), repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
