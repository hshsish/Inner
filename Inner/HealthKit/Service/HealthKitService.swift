//
//  HealthKitService.swift
//  Inner
//
//  Created by Karina Kazbekova on 30.09.2026.
//
import Foundation

protocol HealthKitService: Sendable {
    func requestAuthorization() async throws

    func fetchLatestHealthSnapshot(
        for date: Date
    ) async throws -> HealthSnapshot?

    func fetchHealthHistory(
        in range: DateRange
    ) async throws -> [HealthSnapshot]

    func fetchTimedHealthSamples(in range: DateRange) async throws -> [TimedHealthSample]
    func fetchSleepVitalSamples(in range: DateRange) async throws -> [TimedHealthSample]
    func fetchSleepSnapshot(for date: Date) async throws -> SleepSnapshot?
    func fetchActivityProgress(for date: Date) async throws -> ActivityProgress
}

struct TimedHealthSample: Identifiable, Sendable, Codable {
    let id: UUID
    let date: Date
    let metric: TimedHealthMetric
    let value: Double
}

enum TimedHealthMetric: String, Sendable, Codable {
    case hrv
    case heartRate
    case respiratoryRate
    case restingHeartRate
    case steps
    case activeEnergy
}

struct ActivityProgress: Sendable {
    let currentSteps: Double?
    let usualStepsAtThisTime: Double?
    let currentEnergy: Double?
    let usualEnergyAtThisTime: Double?
    let comparisonDays: Int
    let daylightSeconds: Double?
}
