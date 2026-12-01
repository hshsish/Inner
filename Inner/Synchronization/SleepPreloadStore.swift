import Foundation
import Observation

@MainActor
@Observable
final class SleepPreloadStore {
    private(set) var snapshot: SleepSnapshot?
    private(set) var vitals: [TimedHealthSample] = []
    private(set) var recentHistory: [SleepSnapshot] = []
    private(set) var isLoaded = false
    private(set) var isRefreshing = false
    private var preloadTask: Task<Void, Never>?
    private let cache: SleepCacheRepository

    init(cache: SleepCacheRepository) {
        self.cache = cache
        if let cached = cache.load() {
            snapshot = cached.0
            vitals = cached.1
            recentHistory = cached.2
            isLoaded = cached.0 != nil
        }
    }

    /// Reads the local cache immediately, then refreshes it from HealthKit.
    /// Call once during application startup, never from a detail screen.
    func preload(using service: HealthKitService, forceRefresh: Bool = false) async {
        if let preloadTask { await preloadTask.value; return }
        if isLoaded && !forceRefresh { return }
        let task = Task { [weak self] in
            guard let self else { return }
            self.isRefreshing = true
            defer { self.isRefreshing = false; self.preloadTask = nil }
            let now = Date()
            do {
                async let sleepTask = service.fetchSleepSnapshot(for: now)
                let historyStart = Calendar.current.date(byAdding: .day, value: -21, to: now) ?? now.addingTimeInterval(-21 * 86_400)
                async let historyTask = service.fetchHealthHistory(in: DateRange(start: historyStart, end: now))
                let (freshSleep, healthHistory) = try await (sleepTask, historyTask)
                let history = healthHistory.compactMap(\.sleep)
                var freshVitals: [TimedHealthSample] = []
                if let start = freshSleep?.startDate, let end = freshSleep?.endDate, end > start {
                    freshVitals = (try? await service.fetchSleepVitalSamples(in: DateRange(start: start, end: end))) ?? []
                }
                self.snapshot = freshSleep ?? self.snapshot
                if freshSleep != nil { self.vitals = freshVitals }
                self.recentHistory = history
                try? self.cache.save(snapshot: self.snapshot, vitals: self.vitals, history: self.recentHistory)
                self.isLoaded = true
            } catch {
                // Keep previously cached values available when HealthKit is offline or denied.
                self.isLoaded = self.snapshot != nil
            }
        }
        preloadTask = task
        // When a previous session is cached, keep it visible and let the
        // refresh continue in the background instead of blocking app startup.
        if isLoaded { return }
        await task.value
    }
}
