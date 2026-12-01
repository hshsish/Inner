import SwiftUI

struct SettingsView: View {
    private let container: AppContainer
    @AppStorage("inner.appearance") private var appearance = "system"
    @AppStorage("inner.language") private var language = "system"
    @AppStorage("inner.checkInReminders.enabled") private var checkInRemindersEnabled = false
    @State private var reminderMessage: String?
    @State private var reminderTime: Date = Calendar.current.date(from: DateComponents(hour: 20, minute: 0)) ?? Date()
    @AppStorage("inner.watchChargingReminders.enabled") private var watchChargingRemindersEnabled = false
    @AppStorage("inner.healthNotifications.hrv") private var hrvNotificationsEnabled = false
    @AppStorage("inner.healthNotifications.sleep") private var sleepNotificationsEnabled = false
    @AppStorage("inner.healthNotifications.dailySummary") private var dailySummaryEnabled = false
    @State private var watchChargingReminderTime: Date = Calendar.current.date(from: DateComponents(hour: 21, minute: 30)) ?? Date()
    @State private var isSyncing = false
    @State private var syncMessage: String?

    init(container: AppContainer) { self.container = container }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    healthCard
                    preferencesSection
                    remindersSection
                    privacySection
                    aboutSection
                    footer
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 38)
            }
            .background(InnerStyle.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                var components = DateComponents()
                components.hour = UserDefaults.standard.object(forKey: "inner.checkInReminders.hour") as? Int ?? 20
                components.minute = UserDefaults.standard.object(forKey: "inner.checkInReminders.minute") as? Int ?? 0
                reminderTime = Calendar.current.date(from: components) ?? reminderTime
                components.hour = UserDefaults.standard.object(forKey: "inner.watchChargingReminders.hour") as? Int ?? 21
                components.minute = UserDefaults.standard.object(forKey: "inner.watchChargingReminders.minute") as? Int ?? 30
                watchChargingReminderTime = Calendar.current.date(from: components) ?? watchChargingReminderTime
            }
            .onChange(of: language) { _, _ in
                Task { await CheckInReminderManager.shared.refreshIfEnabled() }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("MAKE IT YOURS").font(.system(size: 11, weight: .bold, design: .rounded)).tracking(2.7).foregroundStyle(InnerStyle.lavender)
            Text("Settings").font(.system(size: 32, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text("A calm space, set up your way.").font(.system(size: 14)).foregroundStyle(InnerStyle.muted)
        }
    }

    private var healthCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 12) {
                Image(systemName: "heart.text.square.fill").font(.system(size: 19)).foregroundStyle(InnerStyle.peach)
                    .frame(width: 44, height: 44).background(InnerStyle.peach.opacity(0.13), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text("Apple Health").font(.system(size: 15, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                    Text(LocalizedStringKey(container.preferences.healthKitRequested ? "Permission request completed · data may be limited" : "Not connected yet"))
                        .font(.system(size: 11)).foregroundStyle(InnerStyle.muted)
                }
                Spacer()
                Circle().fill(container.preferences.healthKitRequested ? InnerStyle.mint : InnerStyle.peach.opacity(0.8)).frame(width: 7, height: 7)
            }
            Text("INNER uses health data such as sleep, HRV, resting heart rate and activity to help you understand your daily patterns.")
                .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            Button { Task { await syncHealthData() } } label: {
                HStack(spacing: 8) {
                    if isSyncing { ProgressView().tint(InnerStyle.lavender) } else { Image(systemName: "arrow.clockwise") }
                    Text(LocalizedStringKey(isSyncing ? "Syncing Apple Health…" : "Sync Apple Health now"))
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold))
                }
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(InnerStyle.lavender).padding(.top, 4)
            }
            .buttonStyle(.plain).disabled(isSyncing)
            if let syncMessage { Text(syncMessage).font(.system(size: 11)).foregroundStyle(InnerStyle.muted) }
            Text("Review or change INNER’s permissions in the Health app → your profile → Apps and Services.")
                .font(.system(size: 11, weight: .medium)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
        }
        .padding(17).background(InnerStyle.cardBackground())
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            InnerSectionTitle(title: "Preferences", subtitle: "Your current app experience")
            VStack(spacing: 0) {
                preferenceRow(icon: "circle.lefthalf.filled", title: "Appearance", detail: "Choose light, dark or system appearance") {
                    Picker("Appearance", selection: $appearance) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                    .pickerStyle(.menu).tint(InnerStyle.lavender).labelsHidden()
                }
                Divider().overlay(InnerStyle.primaryText.opacity(0.07))
                preferenceRow(icon: "globe", title: "Language", detail: "Choose the app language") {
                    Picker("Language", selection: $language) {
                        Text("English").tag("en")
                        Text("Русский").tag("ru")
                        Text("Español").tag("es")
                    }
                    .pickerStyle(.menu).tint(InnerStyle.lavender).labelsHidden()
                }
            }
            .padding(.horizontal, 15).background(InnerStyle.cardBackground())
        }
    }

    private var remindersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            InnerSectionTitle(title: "Daily check-in reminders", subtitle: "A gentle reminder every day")
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(InnerStyle.lavender)
                        .frame(width: 36, height: 36)
                        .background(InnerStyle.lavender.opacity(0.12), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Check-in reminder")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(InnerStyle.primaryText)
                        Text("Daily notification at")
                            .font(.system(size: 10))
                            .foregroundStyle(InnerStyle.muted)
                        Text(reminderTime, format: .dateTime.hour().minute())
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(InnerStyle.lavender)
                    }
                    Spacer()
                    Toggle("Check-in reminder", isOn: $checkInRemindersEnabled)
                        .labelsHidden()
                        .tint(InnerStyle.lavender)
                        .onChange(of: checkInRemindersEnabled) { _, enabled in
                            Task {
                                if enabled {
                                    let allowed = await CheckInReminderManager.shared.enable()
                                    if !allowed {
                                        checkInRemindersEnabled = false
                                        reminderMessage = String(localized: "Notifications are disabled. Allow them in iOS Settings to receive reminders.")
                                    } else {
                                        reminderMessage = String(localized: "Reminders are enabled.")
                                    }
                                } else {
                                    CheckInReminderManager.shared.disable()
                                    reminderMessage = String(localized: "Reminders are turned off.")
                                }
                            }
                        }
                }
                DatePicker("Reminder time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                    .tint(InnerStyle.lavender)
                    .font(.system(size: 12, weight: .medium))
                    .onChange(of: reminderTime) { _, newValue in
                        let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        UserDefaults.standard.set(components.hour ?? 20, forKey: "inner.checkInReminders.hour")
                        UserDefaults.standard.set(components.minute ?? 0, forKey: "inner.checkInReminders.minute")
                        if checkInRemindersEnabled {
                            Task { await CheckInReminderManager.shared.refreshIfEnabled() }
                        }
                    }
                Text("INNER will remind you to record mood, energy and stress. You can turn reminders off at any time.")
                    .font(.system(size: 11))
                    .foregroundStyle(InnerStyle.muted)
                    .lineSpacing(3)
                if let reminderMessage {
                    Text(reminderMessage)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(InnerStyle.muted)
                }
                Divider().overlay(InnerStyle.primaryText.opacity(0.07)).padding(.vertical, 5)
                HStack(spacing: 12) {
                    Image(systemName: "applewatch.radiowaves.left.and.right")
                        .font(.system(size: 16))
                        .foregroundStyle(InnerStyle.blue)
                        .frame(width: 36, height: 36)
                        .background(InnerStyle.blue.opacity(0.12), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Charge Apple Watch")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(InnerStyle.primaryText)
                        Text("Before-bed charging reminder")
                            .font(.system(size: 10))
                            .foregroundStyle(InnerStyle.muted)
                        Text(watchChargingReminderTime, format: .dateTime.hour().minute())
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(InnerStyle.blue)
                    }
                    Spacer()
                    Toggle("Watch charging reminder", isOn: $watchChargingRemindersEnabled)
                        .labelsHidden()
                        .tint(InnerStyle.blue)
                        .onChange(of: watchChargingRemindersEnabled) { _, enabled in
                            Task {
                                if enabled {
                                    let allowed = await CheckInReminderManager.shared.enableChargingReminder()
                                    if !allowed {
                                        watchChargingRemindersEnabled = false
                                        reminderMessage = String(localized: "Notifications are disabled. Allow them in iOS Settings to receive reminders.")
                                    } else {
                                        reminderMessage = String(localized: "Watch charging reminder is enabled.")
                                    }
                                } else {
                                    CheckInReminderManager.shared.disableChargingReminder()
                                    reminderMessage = String(localized: "Watch charging reminder is turned off.")
                                }
                            }
                        }
                }
                DatePicker("Watch charging reminder time", selection: $watchChargingReminderTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                    .tint(InnerStyle.blue)
                    .font(.system(size: 12, weight: .medium))
                    .onChange(of: watchChargingReminderTime) { _, newValue in
                        let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        UserDefaults.standard.set(components.hour ?? 21, forKey: "inner.watchChargingReminders.hour")
                        UserDefaults.standard.set(components.minute ?? 30, forKey: "inner.watchChargingReminders.minute")
                        if watchChargingRemindersEnabled {
                            Task { await CheckInReminderManager.shared.refreshIfEnabled() }
                        }
                    }
                Text("INNER will remind you to charge your Apple Watch before bed so sleep tracking can work overnight. The reminder does not check the watch battery level.")
                    .font(.system(size: 11))
                    .foregroundStyle(InnerStyle.muted)
                    .lineSpacing(3)
                Divider().overlay(InnerStyle.primaryText.opacity(0.07)).padding(.vertical, 5)
                Text("Health insights").font(.system(size: 13, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                healthNotificationToggle(
                    title: "HRV changes",
                    detail: "Notify me about significant HRV changes and recovery.",
                    icon: "waveform.path.ecg",
                    isOn: $hrvNotificationsEnabled
                )
                healthNotificationToggle(
                    title: "Sleep report",
                    detail: "Send sleep duration and sleep score after sleep data is available.",
                    icon: "moon.zzz.fill",
                    isOn: $sleepNotificationsEnabled
                )
                healthNotificationToggle(
                    title: "Daily summary · 23:00",
                    detail: "Steps, time in daylight, active calories and HRV status.",
                    icon: "chart.bar.xaxis",
                    isOn: $dailySummaryEnabled
                )
            }
            .padding(16)
            .background(InnerStyle.cardBackground())
        }
    }

    private func healthNotificationToggle(
        title: String,
        detail: String,
        icon: String,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(InnerStyle.lavender)
                .frame(width: 34, height: 34)
                .background(InnerStyle.lavender.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(title))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(InnerStyle.primaryText)
                Text(LocalizedStringKey(detail))
                    .font(.system(size: 10))
                    .foregroundStyle(InnerStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Toggle(LocalizedStringKey(title), isOn: isOn)
                .labelsHidden()
                .tint(InnerStyle.lavender)
                .onChange(of: isOn.wrappedValue) { _, enabled in
                    Task {
                        if enabled {
                            let allowed = await HealthNotificationManager.shared.requestPermission()
                            if !allowed {
                                isOn.wrappedValue = false
                            } else {
                                if title == "HRV changes" {
                                    HealthKitHRVObserver.shared.start(syncCoordinator: container.dataSyncCoordinator)
                                }
                                do { try await container.dataSyncCoordinator.syncToday() } catch { }
                            }
                        } else if title == "HRV changes" {
                            HealthKitHRVObserver.shared.stop()
                        }
                        HealthNotificationManager.shared.refreshSettings()
                    }
                }
        }
        .padding(.vertical, 5)
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            InnerSectionTitle(title: "Privacy & data")
            VStack(alignment: .leading, spacing: 11) {
                Label("Your health permissions stay under your control", systemImage: "hand.raised.fill")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(InnerStyle.primaryText)
                Text("Manage which categories INNER can read directly in Apple Health. You can change access at any time.")
                    .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
                Divider().overlay(InnerStyle.primaryText.opacity(0.07))
                Label("Local-first storage", systemImage: "externaldrive.fill").font(.system(size: 13, weight: .medium)).foregroundStyle(InnerStyle.primaryText)
                Text("INNER keeps its analysis and check-in history on this device. Health permissions can be changed at any time in Apple Health.")
                    .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            }
            .padding(17).background(InnerStyle.cardBackground())
        }
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            InnerSectionTitle(title: "About")
            HStack(spacing: 13) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(LinearGradient(colors: [InnerStyle.lavender.opacity(0.9), InnerStyle.blue.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 52, height: 52)
                    Image(systemName: "sparkle").font(.system(size: 22, weight: .light)).foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("INNER").font(.system(size: 15, weight: .bold, design: .rounded)).tracking(2).foregroundStyle(InnerStyle.primaryText)
                    Text("Personal wellness, with perspective.").font(.system(size: 11)).foregroundStyle(InnerStyle.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("VERSION").font(.system(size: 8, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
                    Text(appVersion).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                }
            }
            .padding(16).background(InnerStyle.cardBackground())
        }
    }

    private var footer: some View {
        Text("Made for a more mindful everyday.").font(.system(size: 11, weight: .medium))
            .foregroundStyle(InnerStyle.muted.opacity(0.75)).frame(maxWidth: .infinity).padding(.top, 2)
    }

    private func preferenceRow<Accessory: View>(icon: String, title: String, detail: String, @ViewBuilder accessory: () -> Accessory) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 15, weight: .medium)).foregroundStyle(InnerStyle.lavender)
                .frame(width: 34, height: 34).background(InnerStyle.lavender.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(title)).font(.system(size: 13, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                Text(LocalizedStringKey(detail)).font(.system(size: 10)).foregroundStyle(InnerStyle.muted)
            }
            Spacer(minLength: 6)
            accessory()
        }
        .padding(.vertical, 12)
    }

    @MainActor
    private func syncHealthData() async {
        guard !isSyncing else { return }
        isSyncing = true
        syncMessage = nil
        do {
            try await container.dataSyncCoordinator.syncHistory(days: 90)
            try await container.dataSyncCoordinator.syncToday()
            syncMessage = String(localized: "Your available Apple Health data is up to date.")
        } catch {
            syncMessage = String(format: String(localized: "Could not sync: %@"), error.localizedDescription)
        }
        isSyncing = false
    }
}
