import Foundation
import HealthKit
import os

/// Wakes INNER when HealthKit receives a new HRV sample. iOS controls the
/// exact delivery time, but immediate background delivery is requested.
@MainActor
final class HealthKitHRVObserver {
    static let shared = HealthKitHRVObserver()

    private let healthStore = HKHealthStore()
    private var observerQuery: HKObserverQuery?

    private init() {}

    func start(syncCoordinator: DataSyncCoordinator) {
        guard UserDefaults.standard.bool(forKey: "inner.healthNotifications.hrv"),
              observerQuery == nil,
              HKHealthStore.isHealthDataAvailable(),
              let hrvType = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else {
            return
        }

        let query = HKObserverQuery(sampleType: hrvType, predicate: nil) { _, completionHandler, error in
            guard error == nil else {
                completionHandler()
                return
            }

            Task { @MainActor in
                do {
                    try await syncCoordinator.syncToday()
                } catch {
                    AppLogger.sync.error("HRV background update failed: \(error.localizedDescription)")
                }
                completionHandler()
            }
        }

        observerQuery = query
        healthStore.execute(query)
        healthStore.enableBackgroundDelivery(for: hrvType, frequency: .immediate) { _, error in
            if let error {
                AppLogger.sync.error("Could not enable HRV background delivery: \(error.localizedDescription)")
            }
        }
    }

    func stop() {
        guard let observerQuery else { return }
        healthStore.stop(observerQuery)
        self.observerQuery = nil
        if let hrvType = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN) {
            healthStore.disableBackgroundDelivery(for: hrvType) { _, _ in }
        }
    }
}
