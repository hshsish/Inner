import Foundation
import WidgetKit

struct InnerWidgetSnapshot: Codable {
    let hrv: Double?
    let stress: Int?
    let heartRate: Double?
    let restingHeartRate: Double?
    let sleepHours: Double?
    let updatedAt: Date
}

enum InnerWidgetSnapshotStore {
    static let suiteName = "group.fobos.Inner"
    static let key = "inner.widget.snapshot"

    static func save(health: HealthSnapshot?, baselines: [HealthMetric: BaselineSnapshot]) {
        let hrv = health?.hrv
        var signals: [(value: Double, baseline: BaselineSnapshot, isHRV: Bool)] = []
        if let value = health?.hrv, let baseline = baselines[.hrv], baseline.median > 0 {
            signals.append((value, baseline, true))
        }
        if let value = health?.restingHeartRate, let baseline = baselines[.restingHeartRate], baseline.median > 0 {
            signals.append((value, baseline, false))
        }
        if let value = health?.respiratoryRate, let baseline = baselines[.respiratoryRate], baseline.median > 0 {
            signals.append((value, baseline, false))
        }
        let stress: Int? = signals.isEmpty ? nil : {
            let deviations = signals.map { signal -> Double in
                let scale = signal.baseline.mad > 0 ? 1.4826 * signal.baseline.mad : signal.baseline.median * (signal.isHRV ? 0.10 : 0.08)
                let difference = signal.isHRV ? signal.baseline.median - signal.value : signal.value - signal.baseline.median
                return min(3, max(-3, difference / max(scale, 0.001)))
            }
            let mean = deviations.reduce(0, +) / Double(deviations.count)
            return min(100, max(0, Int((50 + mean * 15).rounded())))
        }()
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }

        // Avoid waking WidgetKit on every dashboard refresh when HealthKit
        // has not supplied a new HRV/stress value.
        if let oldData = defaults.data(forKey: key),
           let old = try? JSONDecoder().decode(InnerWidgetSnapshot.self, from: oldData),
           old.hrv == hrv,
           old.stress == stress,
           old.heartRate == health?.heartRate,
           old.restingHeartRate == health?.restingHeartRate,
           old.sleepHours == health?.sleep.map({ $0.duration / 3600 }) {
            return
        }

        let snapshot = InnerWidgetSnapshot(
            hrv: hrv,
            stress: stress,
            heartRate: health?.heartRate,
            restingHeartRate: health?.restingHeartRate,
            sleepHours: health?.sleep.map { $0.duration / 3600 },
            updatedAt: Date()
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: key)
        WidgetCenter.shared.reloadTimelines(ofKind: "InnerHealthWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "InnerHRVLockWidget")
        Task { @MainActor in WatchConnectivityBridge.shared.sendLatestSnapshot() }
    }
}
