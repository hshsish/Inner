import Foundation
import UserNotifications

@MainActor
final class CheckInReminderManager {
    static let shared = CheckInReminderManager()
    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "inner.checkin.reminder."
    private let chargingIdentifierPrefix = "inner.watchCharging.reminder."
    private init() {}

    private var selectedLanguage: String {
        let saved = UserDefaults.standard.string(forKey: "inner.language") ?? "system"
        if saved != "system" { return saved }
        let code = String((Locale.preferredLanguages.first ?? "en").prefix(2))
        return ["ru", "es"].contains(code) ? code : "en"
    }

    private func notificationText(_ key: String) -> String {
        let language = selectedLanguage
        let strings: [String: [String: String]] = [
            "checkin.title": [
                "en": "Time for your INNER check-in",
                "ru": "Время отметить самочувствие в INNER",
                "es": "Es hora de registrar tu estado en INNER"
            ],
            "checkin.body": [
                "en": "Take a moment to record your mood, energy and stress.",
                "ru": "Удели минуту, чтобы отметить настроение, энергию и стресс.",
                "es": "Dedica un momento a registrar tu ánimo, energía y estrés."
            ],
            "charging.title": [
                "en": "Charge your Apple Watch",
                "ru": "Поставь Apple Watch на зарядку",
                "es": "Carga tu Apple Watch"
            ],
            "charging.body": [
                "en": "Put your Apple Watch on the charger before bed so it can track your sleep tonight.",
                "ru": "Поставь Apple Watch на зарядку перед сном, чтобы часы записали сегодняшний сон.",
                "es": "Pon tu Apple Watch a cargar antes de dormir para registrar tu sueño esta noche."
            ]
        ]
        return strings[key]?[language] ?? strings[key]?["en"] ?? key
    }

    func enable() async -> Bool {
        do {
            let current = await center.notificationSettings()
            let allowed: Bool
            switch current.authorizationStatus {
            case .authorized, .provisional, .ephemeral: allowed = true
            case .notDetermined: allowed = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            case .denied: allowed = false
            @unknown default: allowed = false
            }
            guard allowed else { return false }
            scheduleRollingQueue()
            return true
        } catch { return false }
    }

    func enableChargingReminder() async -> Bool {
        do {
            let current = await center.notificationSettings()
            let allowed: Bool
            switch current.authorizationStatus {
            case .authorized, .provisional, .ephemeral: allowed = true
            case .notDetermined: allowed = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            case .denied: allowed = false
            @unknown default: allowed = false
            }
            guard allowed else { return false }
            scheduleChargingQueue()
            return true
        } catch { return false }
    }

    func refreshIfEnabled() async {
        let checkInEnabled = UserDefaults.standard.bool(forKey: "inner.checkInReminders.enabled")
        let chargingEnabled = UserDefaults.standard.bool(forKey: "inner.watchChargingReminders.enabled")
        guard checkInEnabled || chargingEnabled else { return }
        let current = await center.notificationSettings()
        guard current.authorizationStatus == .authorized || current.authorizationStatus == .provisional else { return }
        if checkInEnabled { scheduleRollingQueue() }
        if chargingEnabled { scheduleChargingQueue() }
    }

    func disable() {
        removePending(withPrefix: identifierPrefix)
    }

    func disableChargingReminder() {
        removePending(withPrefix: chargingIdentifierPrefix)
    }

    private func removePending(withPrefix prefix: String) {
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private func scheduleChargingQueue() {
        center.getPendingNotificationRequests { [weak self] requests in
            guard let self else { return }
            let oldIDs = requests.map(\.identifier).filter { $0.hasPrefix(self.chargingIdentifierPrefix) }
            self.center.removePendingNotificationRequests(withIdentifiers: oldIDs)
            let calendar = Calendar.current
            let now = Date()
            let hour = UserDefaults.standard.object(forKey: "inner.watchChargingReminders.hour") as? Int ?? 21
            let minute = UserDefaults.standard.object(forKey: "inner.watchChargingReminders.minute") as? Int ?? 30
            let components = DateComponents(hour: hour, minute: minute)
            var next = calendar.nextDate(after: now, matching: components, matchingPolicy: .nextTime) ?? now.addingTimeInterval(60)
            for index in 0..<30 {
                if index > 0 { next = calendar.date(byAdding: .day, value: 1, to: next) ?? next.addingTimeInterval(86_400) }
                let content = UNMutableNotificationContent()
                content.title = self.notificationText("charging.title")
                content.body = self.notificationText("charging.body")
                content.sound = .default
                let date = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: next)
                let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: false)
                let request = UNNotificationRequest(identifier: "\(self.chargingIdentifierPrefix)\(index)", content: content, trigger: trigger)
                self.center.add(request)
            }
        }
    }

    private func scheduleRollingQueue() {
        center.getPendingNotificationRequests { [weak self] requests in
            guard let self else { return }
            let oldIDs = requests.map(\.identifier).filter { $0.hasPrefix(self.identifierPrefix) }
            self.center.removePendingNotificationRequests(withIdentifiers: oldIDs)
            let calendar = Calendar.current
            let now = Date()
            let hour = UserDefaults.standard.object(forKey: "inner.checkInReminders.hour") as? Int ?? 20
            let minute = UserDefaults.standard.object(forKey: "inner.checkInReminders.minute") as? Int ?? 0
            let reminderComponents = DateComponents(hour: hour, minute: minute)
            var next = calendar.nextDate(after: now, matching: reminderComponents, matchingPolicy: .nextTime) ?? now.addingTimeInterval(60)
            for index in 0..<30 {
                if index > 0 { next = calendar.date(byAdding: .day, value: 1, to: next) ?? next.addingTimeInterval(86_400) }
                let content = UNMutableNotificationContent()
                content.title = self.notificationText("checkin.title")
                content.body = self.notificationText("checkin.body")
                content.sound = .default
                let date = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: next)
                let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: false)
                let request = UNNotificationRequest(identifier: "\(self.identifierPrefix)\(index)", content: content, trigger: trigger)
                self.center.add(request)
            }
        }
    }
}
