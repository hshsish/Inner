//
//  AppRootView.swift
//  Inner
//
//  Created by Karina Kazbekova on 01.10.2026.
//
import SwiftUI
import os

struct AppRootView: View {
    private let container: AppContainer
    @State private var isPreparing = true
    @State private var startupMessage: String?
    @AppStorage("inner.appearance") private var appearance = "system"
    @AppStorage("inner.language") private var language = "system"
    @AppStorage("inner.hasCompletedWelcomeV2") private var hasCompletedWelcomeV2 = false
    @AppStorage("inner.autoCheckIn.lastPresentedDay") private var lastAutoCheckInDay = ""

    init(container: AppContainer) {
        self.container = container
    }
    
    var body: some View {
        Group {
            if !hasCompletedWelcomeV2 {
                WelcomeView { hasCompletedWelcomeV2 = true }
            } else if isPreparing {
                startupView
            } else {
            switch container.router.route {
            case .morningCheckIn:
                CheckInView(
                    period: .morning,
                    container: container,
                    onClose: { container.router.show(.today) },
                    onComplete: { markDailyCheckInCompleted() }
                )

            case .eveningCheckIn:
                CheckInView(
                    period: .evening,
                    container: container,
                    onClose: { container.router.show(.today) },
                    onComplete: { markDailyCheckInCompleted() }
                )
                
            case .baseline(let metric):
                NavigationStack {
                    BaselineDetailView(metric: metric, container: container)
                }
                
            case .day(let date):
                NavigationStack {
                    DayDetailView(
                        date: date,
                        container: container
                    )
                }
                
            default:
                MainTabView(
                    container: container
                )
            }
            }
        }
        .task(id: hasCompletedWelcomeV2) {
            guard hasCompletedWelcomeV2 else { return }
            await prepareApplication()
        }
        .environment(\.locale, Locale(identifier: resolvedLanguage))
        .preferredColorScheme(preferredColorScheme)
    }

    private var resolvedLanguage: String {
        if language != "system" { return language }
        let preferred = Locale.preferredLanguages.first ?? "en"
        let code = String(preferred.prefix(2))
        return ["ru", "es"].contains(code) ? code : "en"
    }

    private var preferredColorScheme: ColorScheme? {
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    private var startupView: some View {
        VStack(spacing: 14) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(InnerStyle.lavender)
            Text("INNER").font(.system(size: 15, weight: .bold, design: .rounded)).tracking(3).foregroundStyle(InnerStyle.primaryText)
            ProgressView().tint(InnerStyle.lavender)
            Text(startupMessage ?? "Connecting your health data…")
                .font(.system(size: 12)).foregroundStyle(InnerStyle.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(InnerStyle.background.ignoresSafeArea())
    }

    @MainActor
    private func prepareApplication() async {
        container.backgroundSyncCoordinator.register()
        await CheckInReminderManager.shared.refreshIfEnabled()
        do {
            if !container.preferences.healthKitRequested {
                startupMessage = "Requesting Apple Health access…"
                try await container.healthKitService.requestAuthorization()
                container.preferences.healthKitRequested = true
            }

            HealthKitHRVObserver.shared.start(syncCoordinator: container.dataSyncCoordinator)

            // Start the sleep query immediately after HealthKit authorization,
            // in parallel with history import and today's dashboard sync.
            // SleepDetailView can await this same in-flight task if opened early.
            // Warm the persistent sleep cache during startup. On later launches,
            // cached data is already available while this refresh runs.
            await container.sleepPreloadStore.preload(using: container.healthKitService, forceRefresh: true)

            if !container.preferences.hasImportedHealthHistory {
                startupMessage = "Importing your recent health history…"
                try await container.dataSyncCoordinator.syncHistory(days: 90)
                container.preferences.hasImportedHealthHistory = true
            }
            startupMessage = "Refreshing today’s health data…"
            try await container.dataSyncCoordinator.syncToday()
            container.backgroundSyncCoordinator.schedule()
        } catch {
            AppLogger.sync.error("Initial health sync failed: \(error.localizedDescription)")
            startupMessage = "Opening INNER with available data…"
        }
        isPreparing = false
        await presentDailyCheckInIfNeeded()
    }

    private func markDailyCheckInCompleted() {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        lastAutoCheckInDay = formatter.string(from: Date())
        container.router.show(.today)
    }

    @MainActor
    private func presentDailyCheckInIfNeeded() async {
        let now = Date()
        let hour = Calendar.current.component(.hour, from: now)
        guard hour >= 4 else { return }

        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        let dayKey = formatter.string(from: now)
        guard lastAutoCheckInDay != dayKey else { return }

        do {
            let today = container.dateProvider.startOfDay(for: now)
            let existing = try await container.checkInRepository.fetch(for: today)
            let alreadyCompleted = existing?.morningMood != nil &&
                existing?.morningEnergy != nil &&
                existing?.morningStress != nil
            if alreadyCompleted {
                lastAutoCheckInDay = dayKey
                return
            }
            container.router.show(.morningCheckIn)
        } catch {
            AppLogger.sync.error("Could not check daily check-in status: \(error.localizedDescription)")
        }
    }

}
