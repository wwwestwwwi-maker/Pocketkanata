import Foundation
import UserNotifications

enum Notifier {
    private static var center: UNUserNotificationCenter { UNUserNotificationCenter.current() }

    static func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func cancelAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    /// Schedules reminders based on when each stat will drop below the thresholds.
    static func schedule(for g: GameState) {
        center.removeAllPendingNotificationRequests()

        if g.isSleeping {
            let need = max(5, (1 - g.energy) / Rates.sleepGain)
            add(id: "wake", body: "Коната выспалась и хочет играть! ☀️", after: need)
        } else {
            let stats: [(String, Double, Double, String, String)] = [
                ("food", g.satiety, Rates.satiety,
                 "Конате очень хочется есть 🍙 Покорми её — например, шоколадным корнетом!",
                 "Коната голодает 😭 Пожалуйста, покорми её!"),
                ("sleep", g.energy, Rates.energy,
                 "Конате хочется спать 😴 Уложи её в кроватку!",
                 "Коната засыпает на ходу... Уложи её спать 💤"),
                ("clean", g.hygiene, Rates.hygiene,
                 "Конате пора помыться 🛁 Она вся в крошках от корнетов!",
                 "Коната совсем неопрятная... Искупай её 🫧"),
                ("fun", g.fun, Rates.fun,
                 "Конате скучно 🎮 Поиграй с ней в мини-игры!",
                 "Конате очень скучно... Она хочет играть! 🕹️")
            ]
            for (id, value, rate, soft, hard) in stats {
                let t1 = value > 0.25 ? (value - 0.25) / rate : 1800
                let t2 = value > 0.08 ? (value - 0.08) / rate : 7200
                add(id: id + "_low", body: soft, after: t1)
                add(id: id + "_crit", body: hard, after: max(t2, t1 + 3600))
            }
        }
        add(id: "miss1", body: "Коната скучает по тебе 🌸 Зайди поиграть!", after: 24 * 3600)
        add(id: "miss3", body: "Коната ждёт тебя уже три дня... 🥺", after: 72 * 3600)
    }

    private static func add(id: String, body: String, after seconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = "Pocket Konata"
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(5, seconds), repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
