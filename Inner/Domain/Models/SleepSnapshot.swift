import Foundation

struct SleepStageInterval: Codable, Sendable, Equatable, Identifiable {
    let id: UUID
    let stage: String
    let start: Date
    let end: Date

    init(stage: String, start: Date, end: Date) {
        self.id = UUID()
        self.stage = stage
        self.start = start
        self.end = end
    }
}

struct SleepSnapshot: Codable, Sendable, Equatable {
    let duration: TimeInterval
    let awakeDuration: TimeInterval
    let remDuration: TimeInterval
    let coreDuration: TimeInterval
    let deepDuration: TimeInterval
    var startDate: Date? = nil
    var endDate: Date? = nil
    var stageIntervals: [SleepStageInterval]? = nil

    var timeInBed: TimeInterval {
        duration + awakeDuration
    }

    var efficiency: Double? {
        guard timeInBed > 0 else { return nil }
        return min(1, max(0, duration / timeInBed))
    }

    /// A transparent wellness estimate, not a clinical or Apple Health score.
    var score: Int? {
        guard duration > 0 else { return nil }
        let durationScore = min(duration / (8 * 60 * 60), 1) * 60
        let continuityScore = (efficiency ?? 0) * 25
        let stageDataScore = (remDuration + deepDuration) > 0 ? 15.0 : 7.5
        return Int((durationScore + continuityScore + stageDataScore).rounded())
    }

    var remPercentage: Double { duration > 0 ? remDuration / duration : 0 }
    var deepPercentage: Double { duration > 0 ? deepDuration / duration : 0 }
    var corePercentage: Double { duration > 0 ? coreDuration / duration : 0 }
}
