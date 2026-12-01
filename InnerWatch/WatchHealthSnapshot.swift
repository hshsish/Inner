import Foundation

struct WatchHealthSnapshot: Decodable {
    let hrv: Double?
    let stress: Int?
    let heartRate: Double?
    let restingHeartRate: Double?
    let sleepHours: Double?
    let updatedAt: Date

    static func load() -> WatchHealthSnapshot {
        if let data = UserDefaults(suiteName: "group.fobos.Inner")?.data(forKey: "inner.widget.snapshot"),
           let value = try? JSONDecoder().decode(WatchHealthSnapshot.self, from: data) { return value }
        return WatchHealthSnapshot(hrv: nil, stress: nil, heartRate: nil, restingHeartRate: nil, sleepHours: nil, updatedAt: .now)
    }

    var hrvText: String { hrv.map { String(Int($0.rounded())) } ?? "—" }
    var stressText: String { stress.map(String.init) ?? "—" }
    var heartRateText: String { heartRate.map { String(Int($0.rounded())) } ?? restingHeartRate.map { String(Int($0.rounded())) } ?? "—" }
    var sleepText: String { sleepHours.map { String(format: "%.1f", $0) } ?? "—" }
    var sleepProgress: Double { min(1, max(0, (sleepHours ?? 0) / 8)) }
    var hrvProgress: Double { min(1, max(0, (hrv ?? 0) / 100)) }
    var stressProgress: Double { min(1, max(0, Double(stress ?? 0) / 100)) }
    var heartProgress: Double { min(1, max(0, (heartRate ?? restingHeartRate ?? 0) / 180)) }
    var stressStatus: String {
        guard let stress else { return "No data" }
        if stress < 30 { return "Low" }
        if stress < 60 { return "Balanced" }
        return "High"
    }
    var stressDescription: String {
        guard let stress else { return "No data" }
        if stress < 30 { return "Calm state" }
        if stress < 60 { return "Within normal range" }
        return "High load"
    }
    var updatedAtText: String { String(format: NSLocalizedString("watch.updated", comment: "Updated timestamp"), updatedAt.formatted(date: .omitted, time: .shortened)) }
}

