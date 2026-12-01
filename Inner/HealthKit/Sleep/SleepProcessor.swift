import Foundation
import HealthKit

struct SleepProcessor: Sendable {
    private enum StageKind: String {
        case awake = "Awake"
        case rem = "REM"
        case core = "Core"
        case deep = "Deep"

        var priority: Int {
            switch self {
            case .rem, .deep, .core: 3
            case .awake: 2
            }
        }
    }

    func process(samples: [HKCategorySample]) -> SleepSnapshot? {
        let recognized = samples.compactMap { sample -> (HKCategorySample, StageKind)? in
            switch sample.value {
            case HKCategoryValueSleepAnalysis.awake.rawValue: (sample, .awake)
            case HKCategoryValueSleepAnalysis.asleepREM.rawValue: (sample, .rem)
            case HKCategoryValueSleepAnalysis.asleepCore.rawValue: (sample, .core)
            case HKCategoryValueSleepAnalysis.asleepDeep.rawValue: (sample, .deep)
            case HKCategoryValueSleepAnalysis.asleep.rawValue,
                 HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue: (sample, .core)
            default: nil
            }
        }
        guard !recognized.isEmpty else { return nil }

        // Normalize overlapping samples from multiple HealthKit sources into one
        // non-overlapping timeline. Explicit stages win over generic asleep samples.
        let boundaries = Array(Set(recognized.flatMap { [$0.0.startDate, $0.0.endDate] })).sorted()
        var normalized: [SleepStageInterval] = []
        if boundaries.count > 1 {
            for index in 0..<(boundaries.count - 1) {
                let start = boundaries[index]
                let end = boundaries[index + 1]
                guard end > start else { continue }
                let active = recognized.filter { $0.0.startDate < end && $0.0.endDate > start }
                guard let chosen = active.max(by: { lhs, rhs in
                    if lhs.1.priority != rhs.1.priority { return lhs.1.priority < rhs.1.priority }
                    // When sources overlap at the same specificity, prefer the sample
                    // that covers the smaller interval (usually the more precise stage).
                    return lhs.0.endDate.timeIntervalSince(lhs.0.startDate) > rhs.0.endDate.timeIntervalSince(rhs.0.startDate)
                }) else { continue }
                if let last = normalized.last, last.stage == chosen.1.rawValue, last.end == start {
                    normalized[normalized.count - 1] = SleepStageInterval(stage: last.stage, start: last.start, end: end)
                } else {
                    normalized.append(SleepStageInterval(stage: chosen.1.rawValue, start: start, end: end))
                }
            }
        }
        guard !normalized.isEmpty else { return nil }

        // A night can contain a long awake break and resume later (for example,
        // waking at 07:00 and returning to bed at 10:00). Keep the main sleep cluster
        // across gaps up to four hours rather than dropping the later sleep segment.
        let sorted = normalized.sorted { $0.start < $1.start }
        var clusters: [[SleepStageInterval]] = []
        for interval in sorted {
            if let last = clusters.indices.last,
               let previous = clusters[last].last,
               interval.start.timeIntervalSince(previous.end) <= 4 * 60 * 60 {
                clusters[last].append(interval)
            } else {
                clusters.append([interval])
            }
        }
        func asleepDuration(_ cluster: [SleepStageInterval]) -> TimeInterval {
            cluster.filter { $0.stage != StageKind.awake.rawValue }
                .reduce(0) { $0 + $1.end.timeIntervalSince($1.start) }
        }
        guard let selected = clusters.max(by: { asleepDuration($0) < asleepDuration($1) }),
              asleepDuration(selected) > 0 else { return nil }

        var awake: TimeInterval = 0
        var rem: TimeInterval = 0
        var core: TimeInterval = 0
        var deep: TimeInterval = 0
        for interval in selected {
            let value = interval.end.timeIntervalSince(interval.start)
            switch interval.stage {
            case StageKind.awake.rawValue: awake += value
            case StageKind.rem.rawValue: rem += value
            case StageKind.deep.rawValue: deep += value
            default: core += value
            }
        }
        let asleep = rem + core + deep
        return SleepSnapshot(
            duration: asleep,
            awakeDuration: awake,
            remDuration: rem,
            coreDuration: core,
            deepDuration: deep,
            startDate: selected.first?.start,
            endDate: selected.last?.end,
            stageIntervals: selected
        )
    }
}
