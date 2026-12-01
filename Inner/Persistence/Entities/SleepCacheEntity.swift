import Foundation
import SwiftData

@Model
final class SleepCacheEntity {
    @Attribute(.unique) var key: String
    var snapshotData: Data?
    var vitalsData: Data
    var historyData: Data
    var updatedAt: Date

    init(key: String = "sleep-cache-v1", snapshotData: Data?, vitalsData: Data, historyData: Data, updatedAt: Date = .now) {
        self.key = key
        self.snapshotData = snapshotData
        self.vitalsData = vitalsData
        self.historyData = historyData
        self.updatedAt = updatedAt
    }
}
