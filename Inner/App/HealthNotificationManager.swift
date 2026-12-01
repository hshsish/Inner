import Foundation
import UserNotifications

/// Local, on-device health notifications. iPhone notifications are mirrored to
/// Apple Watch by watchOS according to the user's notification settings.
@MainActor
final class HealthNotificationManager {
    static let shared = HealthNotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let hrvID = "inner.health.hrv-change"
    private let sleepPrefix = "inner.health.sleep."
    private let summaryID = "inner.health.daily-summary"

    private init() {}

    private var language: String {
        let saved = UserDefaults.standard.string(forKey: "inner.language") ?? "system"
        if saved != "system" { return saved }
        let code = String((Locale.preferredLanguages.first ?? "en").prefix(2))
        return ["ru", "es"].contains(code) ? code : "en"
    }

    private func text(_ key: String, _ values: [String: String] = [:]) -> String {
        let strings: [String: [String: String]] = [
            "hrv.title": ["ru": "Изменение HRV", "en": "HRV change", "es": "Cambio de HRV"],
            "hrv.drop": ["ru": "HRV заметно снизился (\(values["value"] ?? "—") мс). Сегодня постарайтесь снизить нагрузку и отдохнуть.", "en": "Your HRV has dropped noticeably (\(values["value"] ?? "—") ms). Consider taking it easy and resting today.", "es": "Tu HRV ha bajado notablemente (\(values["value"] ?? "—") ms). Intenta reducir la carga y descansar hoy."],
            "hrv.recovery": ["ru": "HRV восстановился до \(values["value"] ?? "—") мс — хороший знак.", "en": "HRV has recovered to \(values["value"] ?? "—") ms — a positive sign.", "es": "El HRV se ha recuperado hasta \(values["value"] ?? "—") ms: es una buena señal."],
            "sleep.title": ["ru": "Ваш сон в INNER", "en": "Your sleep in INNER", "es": "Tu sueño en INNER"],
            "sleep.body": ["ru": "Сегодня вы спали \(values["duration"] ?? "—"). Оценка сна — \(values["score"] ?? "—")/100 (\(values["quality"] ?? "—")).", "en": "You slept \(values["duration"] ?? "—") today. Sleep score: \(values["score"] ?? "—")/100 (\(values["quality"] ?? "—")).", "es": "Hoy has dormido \(values["duration"] ?? "—"). Puntuación del sueño: \(values["score"] ?? "—")/100 (\(values["quality"] ?? "—"))."],
            "summary.title": ["ru": "Ваш день в INNER", "en": "Your day in INNER", "es": "Tu día en INNER"],
            "summary.body": ["ru": "Шаги: \(values["steps"] ?? "—"). На солнце: \(values["daylight"] ?? "—"). Активные калории: \(values["energy"] ?? "—"). HRV: \(values["hrv"] ?? "—") — \(values["state"] ?? "нет данных").", "en": "Steps: \(values["steps"] ?? "—"). Daylight: \(values["daylight"] ?? "—"). Active calories: \(values["energy"] ?? "—"). HRV: \(values["hrv"] ?? "—") — \(values["state"] ?? "no data").", "es": "Pasos: \(values["steps"] ?? "—"). Luz solar: \(values["daylight"] ?? "—"). Calorías activas: \(values["energy"] ?? "—"). HRV: \(values["hrv"] ?? "—") — \(values["state"] ?? "sin datos")."],
            "sleep.excellent": ["ru": "отлично", "en": "excellent", "es": "excelente"],
            "sleep.good": ["ru": "хорошо", "en": "good", "es": "bueno"],
            "sleep.fair": ["ru": "нормально", "en": "fair", "es": "aceptable"],
            "sleep.low": ["ru": "низкая", "en": "low", "es": "baja"],
            "state.low": ["ru": "низкий", "en": "low", "es": "bajo"],
            "state.good": ["ru": "хороший", "en": "good", "es": "bueno"],
            "state.excellent": ["ru": "отличный", "en": "excellent", "es": "excelente"]
        ]
        return strings[key]?[language] ?? strings[key]?["en"] ?? key
    }

    func requestPermission() async -> Bool {
        do {
            let settings = await center.notificationSettings()
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral: return true
            case .denied: return false
            case .notDetermined: return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            @unknown default: return false
            }
        } catch { return false }
    }

    func evaluateHRV(current: Double?, previous: Double?) {
        guard UserDefaults.standard.bool(forKey: "inner.healthNotifications.hrv"),
              let current, current > 0 else { return }
        let previousValue = previous ?? (UserDefaults.standard.object(forKey: "inner.healthNotifications.lastHRV") as? Double)
        defer { UserDefaults.standard.set(current, forKey: "inner.healthNotifications.lastHRV") }
        guard let previousValue, previousValue > 0 else { return }

        let change = (current - previousValue) / previousValue
        let lastAlertValue = UserDefaults.standard.object(forKey: "inner.healthNotifications.lastAlertHRV") as? Double
        let shouldAlertDrop = change <= -0.20 && (lastAlertValue == nil || current < lastAlertValue! * 0.90)
        let shouldAlertRecovery = change >= 0.25 && lastAlertValue != nil
        guard shouldAlertDrop || shouldAlertRecovery else { return }

        let body = shouldAlertDrop
            ? text("hrv.drop", ["value": "\(Int(current.rounded()))"])
            : text("hrv.recovery", ["value": "\(Int(current.rounded()))"])
        post(id: hrvID, title: text("hrv.title"), body: body)
        UserDefaults.standard.set(current, forKey: "inner.healthNotifications.lastAlertHRV")
    }

    func notifySleepIfNeeded(_ sleep: SleepSnapshot?, for date: Date) {
        guard UserDefaults.standard.bool(forKey: "inner.healthNotifications.sleep"),
              let sleep, sleep.duration > 0 else { return }
        let key = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: date))
        guard UserDefaults.standard.string(forKey: "inner.healthNotifications.lastSleepDate") != key else { return }
        let hours = Int(sleep.duration) / 3600
        let minutes = (Int(sleep.duration) % 3600) / 60
        let duration = language == "ru" ? "\(hours) ч \(minutes) мин" : "\(hours)h \(minutes)m"
        let scoreValue = sleep.score
        let score = scoreValue.map(String.init) ?? "—"
        let quality: String
        if let scoreValue {
            quality = text(scoreValue >= 85 ? "sleep.excellent" : scoreValue >= 70 ? "sleep.good" : scoreValue >= 55 ? "sleep.fair" : "sleep.low")
        } else {
            quality = "—"
        }
        post(id: sleepPrefix + key, title: text("sleep.title"), body: text("sleep.body", ["duration": duration, "score": score, "quality": quality]))
        UserDefaults.standard.set(key, forKey: "inner.healthNotifications.lastSleepDate")
    }

    func scheduleDailySummary(snapshot: HealthSnapshot, daylightSeconds: Double?, baselineHRV: Double?) {
        guard UserDefaults.standard.bool(forKey: "inner.healthNotifications.dailySummary") else {
            center.removePendingNotificationRequests(withIdentifiers: [summaryID])
            return
        }
        let steps = snapshot.steps.map { $0.formatted() } ?? "—"
        let energyUnit = language == "ru" ? "ккал" : "kcal"
        let hrvUnit = language == "ru" ? "мс" : "ms"
        let energy = snapshot.activeEnergy.map { "\(Int($0.rounded())) \(energyUnit)" } ?? "—"
        let daylight: String
        if let seconds = daylightSeconds, seconds > 0 {
            let minutes = Int(seconds / 60)
            daylight = language == "ru" ? "\(minutes / 60) ч \(minutes % 60) мин" : "\(minutes / 60)h \(minutes % 60)m"
        } else { daylight = "—" }

        let hrvText = snapshot.hrv.map { "\(Int($0.rounded())) \(hrvUnit)" } ?? "—"
        let state: String
        if let hrv = snapshot.hrv, let baselineHRV, baselineHRV > 0 {
            if hrv < baselineHRV * 0.80 { state = text("state.low") }
            else if hrv >= baselineHRV * 1.15 { state = text("state.excellent") }
            else { state = text("state.good") }
        } else { state = language == "ru" ? "нет данных" : (language == "es" ? "sin datos" : "no data") }

        let content = UNMutableNotificationContent()
        content.title = text("summary.title")
        content.body = text("summary.body", ["steps": steps, "daylight": daylight, "energy": energy, "hrv": hrvText, "state": state])
        content.sound = .default

        var components = DateComponents()
        components.hour = 23
        components.minute = 0
        let now = Date()
        let fireDate = Calendar.current.nextDate(after: now, matching: components, matchingPolicy: .nextTime) ?? now.addingTimeInterval(3600)
        let triggerComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let request = UNNotificationRequest(identifier: summaryID, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false))
        center.add(request)
    }

    func refreshSettings() {
        if !UserDefaults.standard.bool(forKey: "inner.healthNotifications.dailySummary") {
            center.removePendingNotificationRequests(withIdentifiers: [summaryID])
        }
    }

    private func post(id: String, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)))
    }
}
