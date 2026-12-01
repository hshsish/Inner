import Foundation
import SwiftData

@MainActor
final class SleepCacheRepository {
    private let context: ModelContext
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let key = "sleep-cache-v1"

    init(context: ModelContext) { self.context = context }

    func load() -> (SleepSnapshot?, [TimedHealthSample], [SleepSnapshot])? {
        let descriptor = FetchDescriptor<SleepCacheEntity>(predicate: #Predicate { $0.key == "sleep-cache-v1" })
        guard let entity = try? context.fetch(descriptor).first else { return nil }
        let snapshot = entity.snapshotData.flatMap { try? decoder.decode(SleepSnapshot.self, from: $0) }
        let vitals = (try? decoder.decode([TimedHealthSample].self, from: entity.vitalsData)) ?? []
        let history = (try? decoder.decode([SleepSnapshot].self, from: entity.historyData)) ?? []
        return (snapshot, vitals, history)
    }

    func save(snapshot: SleepSnapshot?, vitals: [TimedHealthSample], history: [SleepSnapshot]) throws {
        let descriptor = FetchDescriptor<SleepCacheEntity>(predicate: #Predicate { $0.key == "sleep-cache-v1" })
        let snapshotData = try snapshot.map { try encoder.encode($0) }
        let vitalsData = try encoder.encode(vitals)
        let historyData = try encoder.encode(history)
        if let entity = try context.fetch(descriptor).first {
            entity.snapshotData = snapshotData
            entity.vitalsData = vitalsData
            entity.historyData = historyData
            entity.updatedAt = .now
        } else {
            context.insert(SleepCacheEntity(snapshotData: snapshotData, vitalsData: vitalsData, historyData: historyData))
        }
        try context.save()
    }
}
