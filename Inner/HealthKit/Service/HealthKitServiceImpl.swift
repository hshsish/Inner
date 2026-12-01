//
//  HealthKitServiceImpl.swift
//  Inner
//
//  Created by Karina Kazbekova on 30.09.2026.
//

import Foundation
import HealthKit

final class HealthKitServiceImpl: HealthKitService, @unchecked Sendable {
    private let authorizationManager: HealthKitAuthorizationManager
    private let quantityQueryService: QuantityQueryService
    private let sleepQueryService: SleepQueryService
    private let aggregator: HealthKitAggregator
    private let sleepProcessor: SleepProcessor
    private let dateProvider: AppDateProvider

    init(
        healthStore: HKHealthStore = HKHealthStore(),
        dateProvider: AppDateProvider = AppDateProvider()
    ) {
        self.dateProvider = dateProvider

        authorizationManager = HealthKitAuthorizationManager(
            healthStore: healthStore
        )

        quantityQueryService = QuantityQueryService(
            healthStore: healthStore
        )

        sleepQueryService = SleepQueryService(
            healthStore: healthStore
        )

        aggregator = HealthKitAggregator()
        sleepProcessor = SleepProcessor()
    }

    func requestAuthorization() async throws {
        try await authorizationManager.requestAuthorization()
    }

    func fetchLatestHealthSnapshot(
        for date: Date
    ) async throws -> HealthSnapshot? {
        let startDate = dateProvider.startOfDay(
            for: date
        )

        let endDate = dateProvider.endOfDay(
            for: date
        )

        return try await fetchSnapshot(
            date: date,
            startDate: startDate,
            endDate: endDate
        )
    }

    func fetchSleepSnapshot(for date: Date) async throws -> SleepSnapshot? {
        let dayStart = dateProvider.startOfDay(for: date)
        let start = dateProvider.calendar.date(byAdding: .hour, value: -8, to: dayStart) ?? dayStart
        let end = dateProvider.calendar.date(byAdding: .hour, value: 16, to: dayStart) ?? dateProvider.endOfDay(for: date)
        let samples = try await sleepQueryService.samples(startDate: start, endDate: end)
        return sleepProcessor.process(samples: samples)
    }

    func fetchActivityProgress(for date: Date) async throws -> ActivityProgress {
        let calendar = dateProvider.calendar
        let dayStart = dateProvider.startOfDay(for: date)
        let elapsed = max(0, date.timeIntervalSince(dayStart))
        let currentCutoff = min(date, dateProvider.endOfDay(for: date))
        let historyStart = calendar.date(byAdding: .day, value: -7, to: dayStart) ?? dayStart.addingTimeInterval(-7 * 86_400)

        async let stepSamplesTask = quantityQueryService.samples(type: HealthKitTypeProvider.stepCount, startDate: historyStart, endDate: currentCutoff)
        async let energySamplesTask = quantityQueryService.samples(type: HealthKitTypeProvider.activeEnergyBurned, startDate: historyStart, endDate: currentCutoff)
        async let daylightSamplesTask = quantityQueryService.samples(type: HealthKitTypeProvider.timeInDaylight, startDate: dayStart, endDate: currentCutoff)
        let (stepSamples, energySamples, daylightSamples) = try await (stepSamplesTask, energySamplesTask, daylightSamplesTask)

        func total(_ samples: [HKQuantitySample], day: Date, unit: HKUnit) -> Double {
            let cutoff = day.addingTimeInterval(elapsed)
            return samples.filter { $0.startDate >= day && $0.endDate <= cutoff }
                .reduce(0) { $0 + $1.quantity.doubleValue(for: unit) }
        }

        let currentSteps = total(stepSamples, day: dayStart, unit: .count())
        let currentEnergy = total(energySamples, day: dayStart, unit: .kilocalorie())
        var historicalSteps: [Double] = []
        var historicalEnergy: [Double] = []
        for offset in 1...7 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: dayStart) else { continue }
            let stepTotal = total(stepSamples, day: day, unit: .count())
            let energyTotal = total(energySamples, day: day, unit: .kilocalorie())
            if stepSamples.contains(where: { $0.startDate >= day && $0.startDate < day.addingTimeInterval(86_400) }) { historicalSteps.append(stepTotal) }
            if energySamples.contains(where: { $0.startDate >= day && $0.startDate < day.addingTimeInterval(86_400) }) { historicalEnergy.append(energyTotal) }
        }
        return ActivityProgress(
            currentSteps: stepSamples.isEmpty ? nil : currentSteps,
            usualStepsAtThisTime: historicalSteps.isEmpty ? nil : historicalSteps.reduce(0, +) / Double(historicalSteps.count),
            currentEnergy: energySamples.isEmpty ? nil : currentEnergy,
            usualEnergyAtThisTime: historicalEnergy.isEmpty ? nil : historicalEnergy.reduce(0, +) / Double(historicalEnergy.count),
            comparisonDays: max(historicalSteps.count, historicalEnergy.count),
            daylightSeconds: daylightSamples.reduce(0) { $0 + $1.quantity.doubleValue(for: .second()) }
        )
    }

    func fetchTimedHealthSamples(in range: DateRange) async throws -> [TimedHealthSample] {
        let start = dateProvider.startOfDay(for: range.start)
        let end = range.end
        async let hrvTask = quantityQueryService.samples(type: HealthKitTypeProvider.heartRateVariability, startDate: start, endDate: end)
        async let heartTask = quantityQueryService.samples(type: HealthKitTypeProvider.heartRate, startDate: start, endDate: end)
        async let restingTask = quantityQueryService.samples(type: HealthKitTypeProvider.restingHeartRate, startDate: start, endDate: end)
        async let respiratoryTask = quantityQueryService.samples(type: HealthKitTypeProvider.respiratoryRate, startDate: start, endDate: end)
        async let stepsTask = quantityQueryService.samples(type: HealthKitTypeProvider.stepCount, startDate: start, endDate: end)
        async let energyTask = quantityQueryService.samples(type: HealthKitTypeProvider.activeEnergyBurned, startDate: start, endDate: end)
        let (hrv, heart, resting, respiratory, steps, energy) = try await (hrvTask, heartTask, restingTask, respiratoryTask, stepsTask, energyTask)

        return hrv.map { TimedHealthSample(id: $0.uuid, date: $0.startDate, metric: .hrv, value: $0.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))) }
            + heart.map { TimedHealthSample(id: $0.uuid, date: $0.startDate, metric: .heartRate, value: $0.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute()))) }
            + resting.map { TimedHealthSample(id: $0.uuid, date: $0.startDate, metric: .restingHeartRate, value: $0.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute()))) }
            + respiratory.map { TimedHealthSample(id: $0.uuid, date: $0.startDate, metric: .respiratoryRate, value: $0.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute()))) }
            + steps.map { TimedHealthSample(id: $0.uuid, date: $0.startDate, metric: .steps, value: $0.quantity.doubleValue(for: HKUnit.count())) }
            + energy.map { TimedHealthSample(id: $0.uuid, date: $0.startDate, metric: .activeEnergy, value: $0.quantity.doubleValue(for: HKUnit.kilocalorie())) }
    }

    /// Fetch only the two metrics shown on the sleep detail screen. Avoids the
    /// additional HRV query and reduces work when opening this screen.
    func fetchSleepVitalSamples(in range: DateRange) async throws -> [TimedHealthSample] {
        let start = range.start
        let end = range.end
        async let heartTask = quantityQueryService.samples(type: HealthKitTypeProvider.heartRate, startDate: start, endDate: end)
        async let respiratoryTask = quantityQueryService.samples(type: HealthKitTypeProvider.respiratoryRate, startDate: start, endDate: end)
        let (heart, respiratory) = try await (heartTask, respiratoryTask)

        let heartSamples = heart.map { sample in
            TimedHealthSample(
                id: sample.uuid,
                date: sample.startDate,
                metric: .heartRate,
                value: sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute()))
            )
        }
        let respiratorySamples = respiratory.map { sample in
            TimedHealthSample(
                id: sample.uuid,
                date: sample.startDate,
                metric: .respiratoryRate,
                value: sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute()))
            )
        }
        return heartSamples + respiratorySamples
    }

    func fetchHealthHistory(
        in range: DateRange
    ) async throws -> [HealthSnapshot] {
        let startDate = dateProvider.startOfDay(for: range.start)
        let endDate = range.end
        let sleepStart = dateProvider.calendar.date(byAdding: .hour, value: -6, to: startDate) ?? startDate
        let sleepEnd = dateProvider.calendar.date(byAdding: .hour, value: 12, to: endDate) ?? endDate

        // Fetch each HealthKit category once for the whole import window instead
        // of issuing a separate query for every metric on every day.
        async let heartRateTask = quantityQueryService.samples(type: HealthKitTypeProvider.heartRate, startDate: startDate, endDate: endDate)
        async let restingTask = quantityQueryService.samples(type: HealthKitTypeProvider.restingHeartRate, startDate: startDate, endDate: endDate)
        async let hrvTask = quantityQueryService.samples(type: HealthKitTypeProvider.heartRateVariability, startDate: startDate, endDate: endDate)
        async let respiratoryTask = quantityQueryService.samples(type: HealthKitTypeProvider.respiratoryRate, startDate: startDate, endDate: endDate)
        async let stepsTask = quantityQueryService.samples(type: HealthKitTypeProvider.stepCount, startDate: startDate, endDate: endDate)
        async let energyTask = quantityQueryService.samples(type: HealthKitTypeProvider.activeEnergyBurned, startDate: startDate, endDate: endDate)
        async let weightTask = quantityQueryService.samples(type: HealthKitTypeProvider.bodyMass, startDate: startDate, endDate: endDate)
        async let sleepTask = sleepQueryService.samples(startDate: sleepStart, endDate: sleepEnd)

        let (heartRate, restingHeartRate, hrv, respiratory, steps, energy, weight, allSleep) = try await (
            heartRateTask, restingTask, hrvTask, respiratoryTask,
            stepsTask, energyTask, weightTask, sleepTask
        )

        var snapshots: [HealthSnapshot] = []
        var day = startDate
        while day <= endDate {
            let nextDay = dateProvider.calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
            let dayEnd = min(dateProvider.endOfDay(for: day), endDate)
            let daySleepStart = dateProvider.calendar.date(byAdding: .hour, value: -6, to: day) ?? day
            let daySleepEnd = dateProvider.calendar.date(byAdding: .hour, value: 12, to: day) ?? dayEnd

            let snapshot = buildSnapshot(
                date: day,
                heartRate: heartRate.filter { $0.startDate >= day && $0.startDate <= dayEnd },
                restingHeartRate: restingHeartRate.filter { $0.startDate >= day && $0.startDate <= dayEnd },
                hrv: hrv.filter { $0.startDate >= day && $0.startDate <= dayEnd },
                respiratory: respiratory.filter { $0.startDate >= day && $0.startDate <= dayEnd },
                steps: steps.filter { $0.startDate >= day && $0.startDate <= dayEnd },
                energy: energy.filter { $0.startDate >= day && $0.startDate <= dayEnd },
                weight: weight.filter { $0.startDate >= day && $0.startDate <= dayEnd },
                sleep: allSleep.filter { $0.startDate >= daySleepStart && $0.startDate < daySleepEnd }
            )
            if let snapshot { snapshots.append(snapshot) }
            day = nextDay
        }
        return snapshots
    }


    private func fetchSnapshot(
        date: Date,
        startDate: Date,
        endDate: Date
    ) async throws -> HealthSnapshot? {
        let heartRate = try await quantityQueryService.samples(type: HealthKitTypeProvider.heartRate, startDate: startDate, endDate: endDate)
        let restingHeartRate = try await quantityQueryService.samples(type: HealthKitTypeProvider.restingHeartRate, startDate: startDate, endDate: endDate)
        let hrv = try await quantityQueryService.samples(type: HealthKitTypeProvider.heartRateVariability, startDate: startDate, endDate: endDate)
        let respiratory = try await quantityQueryService.samples(type: HealthKitTypeProvider.respiratoryRate, startDate: startDate, endDate: endDate)
        let steps = try await quantityQueryService.samples(type: HealthKitTypeProvider.stepCount, startDate: startDate, endDate: endDate)
        let energy = try await quantityQueryService.samples(type: HealthKitTypeProvider.activeEnergyBurned, startDate: startDate, endDate: endDate)
        let weight = try await quantityQueryService.samples(type: HealthKitTypeProvider.bodyMass, startDate: startDate, endDate: endDate)

        let sleepStart = dateProvider.calendar.date(byAdding: .hour, value: -6, to: startDate) ?? startDate
        let sleepEnd = dateProvider.calendar.date(byAdding: .hour, value: 12, to: startDate) ?? endDate
        let sleep = try await sleepQueryService.samples(startDate: sleepStart, endDate: sleepEnd)

        return buildSnapshot(
            date: date,
            heartRate: heartRate,
            restingHeartRate: restingHeartRate,
            hrv: hrv,
            respiratory: respiratory,
            steps: steps,
            energy: energy,
            weight: weight,
            sleep: sleep
        )
    }

    private func buildSnapshot(
        date: Date,
        heartRate: [HKQuantitySample],
        restingHeartRate: [HKQuantitySample],
        hrv: [HKQuantitySample],
        respiratory: [HKQuantitySample],
        steps: [HKQuantitySample],
        energy: [HKQuantitySample],
        weight: [HKQuantitySample],
        sleep: [HKCategorySample]
    ) -> HealthSnapshot? {
        let heartRateValues = heartRate.map { $0.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute())) }
        let restingValues = restingHeartRate.map { $0.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute())) }
        let hrvValues = hrv.map { $0.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli)) }
        let respiratoryValues = respiratory.map { $0.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute())) }

        let stepValue = aggregator.sum(steps, unit: HKUnit.count())
        let energyValue = aggregator.sum(energy, unit: HKUnit.kilocalorie())
        let weightSample = aggregator.latest(weight)
        let weightValue = weightSample?.quantity.doubleValue(for: HKUnit.gramUnit(with: .kilo))
        let sleepSnapshot = sleepProcessor.process(samples: sleep)

        let latestSamples = [
            aggregator.latest(heartRate),
            aggregator.latest(restingHeartRate),
            aggregator.latest(hrv),
            aggregator.latest(respiratory),
            weightSample
        ].compactMap { $0 }

        let hasData = !heartRateValues.isEmpty || !restingValues.isEmpty || !hrvValues.isEmpty ||
            !respiratoryValues.isEmpty || !steps.isEmpty || !energy.isEmpty ||
            !weight.isEmpty || sleepSnapshot != nil
        guard hasData else { return nil }

        return HealthSnapshot(
            id: UUID(),
            date: date,
            heartRate: aggregator.median(heartRateValues),
            restingHeartRate: aggregator.median(restingValues),
            hrv: aggregator.median(hrvValues),
            respiratoryRate: aggregator.median(respiratoryValues),
            sleep: sleepSnapshot,
            steps: steps.isEmpty ? nil : Int(stepValue.rounded()),
            activeEnergy: energy.isEmpty ? nil : energyValue,
            weight: weightValue,
            sampleDate: latestSamples.map(\.endDate).max(),
            syncedAt: Date(),
            source: latestSamples.first?.sourceRevision.source.name,
            sourceIdentifier: latestSamples.first?.uuid.uuidString
        )
    }

}
