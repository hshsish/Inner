//
//  DataSyncCoordinator.swift
//  Inner
//
//  Created by Karina Kazbekova on 01.10.2026.
//


import Foundation
import os

@MainActor
final class DataSyncCoordinator {
    private let healthKitService: HealthKitService
    private let healthRepository: HealthRepository
    private let recalculationCoordinator: RecalculationCoordinator
    private let baselineRepository: BaselineRepository
    private let dateProvider: AppDateProvider

    init(
        healthKitService: HealthKitService,
        healthRepository: HealthRepository,
        recalculationCoordinator: RecalculationCoordinator,
        baselineRepository: BaselineRepository,
        dateProvider: AppDateProvider
    ) {
        self.healthKitService = healthKitService
        self.healthRepository = healthRepository
        self.recalculationCoordinator = recalculationCoordinator
        self.baselineRepository = baselineRepository
        self.dateProvider = dateProvider
    }

    func syncToday() async throws {
        let today = Date()

        if let snapshot = try await healthKitService
            .fetchLatestHealthSnapshot(for: today) {
            let previous = try await healthRepository.fetch(for: snapshot.date)
            try await saveOrUpdate(snapshot)

            // Notifications are evaluated only after a successful HealthKit read.
            HealthNotificationManager.shared.evaluateHRV(
                current: snapshot.hrv,
                previous: previous?.hrv
            )
            HealthNotificationManager.shared.notifySleepIfNeeded(
                snapshot.sleep,
                for: snapshot.date
            )

            let activity = try? await healthKitService.fetchActivityProgress(for: today)
            let hrvBaseline = try? await baselineRepository.fetch(metric: .hrv)
            HealthNotificationManager.shared.scheduleDailySummary(
                snapshot: snapshot,
                daylightSeconds: activity?.daylightSeconds,
                baselineHRV: hrvBaseline?.median
            )
        }

        // Recalculate from locally stored history even when there is no new
        // aggregate for today, so existing data can still populate Insights.
        try await recalculationCoordinator.recalculate(
            for: today,
            baselineRange: baselineRange(for: today)
        )
        await refreshWidgetSnapshot(for: today)
    }

    func syncHistory(
        days: Int = 90
    ) async throws {
        let endDate = Date()
        let startDate = dateProvider.dateByAddingDays(
            -(days - 1),
            to: dateProvider.startOfDay(for: endDate)
        )

        let range = DateRange(
            start: startDate,
            end: endDate
        )

        let snapshots = try await healthKitService
            .fetchHealthHistory(in: range)

        for snapshot in snapshots {
            try await saveOrUpdate(snapshot)
        }

        try await recalculationCoordinator.recalculate(
            for: endDate,
            baselineRange: range
        )
        await refreshWidgetSnapshot(for: endDate)
    }


    private func refreshWidgetSnapshot(for date: Date) async {
        do {
            let health = try await healthRepository.fetch(for: date)
            let baselineItems = try await baselineRepository.fetchAll()
            let baselines = Dictionary(uniqueKeysWithValues: baselineItems.map { ($0.metric, $0) })
            InnerWidgetSnapshotStore.save(health: health, baselines: baselines)
        } catch {
            AppLogger.sync.error("Widget snapshot refresh failed: \(error.localizedDescription)")
        }
    }

    private func saveOrUpdate(
        _ snapshot: HealthSnapshot
    ) async throws {
        if let existing = try await healthRepository.fetch(
            for: snapshot.date
        ) {
            let updated = HealthSnapshot(
                id: existing.id,
                date: snapshot.date,
                heartRate: snapshot.heartRate ?? existing.heartRate,
                restingHeartRate: snapshot.restingHeartRate ?? existing.restingHeartRate,
                hrv: snapshot.hrv ?? existing.hrv,
                respiratoryRate: snapshot.respiratoryRate ?? existing.respiratoryRate,
                sleep: snapshot.sleep ?? existing.sleep,
                steps: snapshot.steps ?? existing.steps,
                activeEnergy: snapshot.activeEnergy ?? existing.activeEnergy,
                weight: snapshot.weight ?? existing.weight,
                sampleDate: snapshot.sampleDate ?? existing.sampleDate,
                syncedAt: snapshot.syncedAt ?? existing.syncedAt,
                source: snapshot.source ?? existing.source,
                sourceIdentifier: snapshot.sourceIdentifier ?? existing.sourceIdentifier
            )

            try await healthRepository.update(updated)
        } else {
            try await healthRepository.save(snapshot)
        }
    }

    private func baselineRange(
        for date: Date
    ) -> DateRange {
        let start = dateProvider.dateByAddingDays(
            -89,
            to: dateProvider.startOfDay(for: date)
        )

        return DateRange(
            start: start,
            end: date
        )
    }
}
