import SwiftUI
import Charts

struct SleepDetailView: View {
    @Environment(\.locale) private var appLocale
    let sleep: SleepSnapshot
    var healthKitService: HealthKitService? = nil
    var preloadStore: SleepPreloadStore? = nil
    // Read directly from the observable startup store. When its background
    // HealthKit refresh completes, SwiftUI updates this screen automatically.
    // The detail view itself never starts a HealthKit query or copies a stale snapshot.
    private var displayedSleep: SleepSnapshot { preloadStore?.snapshot ?? sleep }
    private var displayedVitals: [TimedHealthSample] { preloadStore?.vitals ?? [] }
    private var recentSleepHistory: [SleepSnapshot] { preloadStore?.recentHistory ?? [] }

    private struct Stage: Identifiable {
        let id: String
        let duration: TimeInterval
        let color: Color
    }

    private var stages: [Stage] {
        [Stage(id: "Deep", duration: displayedSleep.deepDuration, color: InnerStyle.blue),
         Stage(id: "Core", duration: displayedSleep.coreDuration, color: InnerStyle.lavender),
         Stage(id: "REM", duration: displayedSleep.remDuration, color: InnerStyle.mint),
         Stage(id: "Awake", duration: displayedSleep.awakeDuration, color: InnerStyle.peach)]
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 22) {
                header
                scoreCard
                timelineCard
                stageCard
                respiratoryCard
                heartRateCard
                timingCard
                explanation
            }
            .padding(20)
        }
        .background { InnerStyle.todayBackground().ignoresSafeArea() }
        // Read-only consumer of the observable startup cache. No task,
        // HealthKit query, decoding, or history fetch runs on navigation.
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TODAY’S SLEEP")
                .font(.system(size: 10, weight: .bold)).tracking(2.4).foregroundStyle(InnerStyle.lavender)
            Text("Sleep details")
                .font(.system(size: 29, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text(Date.now.formatted(.dateTime.locale(appLocale).weekday(.wide).month(.wide).day()).uppercased())
                .font(.system(size: 11, weight: .medium)).foregroundStyle(InnerStyle.muted).tracking(1)
        }
    }

    private var scoreCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SLEEP SCORE").font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(InnerStyle.muted)
                    Text(displayedSleep.score.map(String.init) ?? "—")
                        .font(.system(size: 48, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(InnerStyle.primaryText)
                }
                Spacer()
                Image(systemName: "moon.zzz.fill").font(.system(size: 35, weight: .light)).foregroundStyle(InnerStyle.lavender)
            }
            Text(LocalizedStringKey(scoreDescription))
                .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            HStack(spacing: 0) {
                metric(title: "ASLEEP", value: duration(displayedSleep.duration))
                metric(title: "IN BED", value: duration(displayedSleep.timeInBed))
                metric(title: "EFFICIENCY", value: displayedSleep.efficiency.map { "\(Int(($0 * 100).rounded()))%" } ?? "—")
            }
        }
        .padding(18).background(InnerStyle.cardBackground())
    }


    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SleepTimelineChart(sleep: displayedSleep)
        }
        .padding(17)
        .background(InnerStyle.cardBackground())
    }

    private var respiratoryCard: some View {
        SleepVitalTimelineChart(
            title: "Respiratory rate",
            subtitle: "Measurements recorded while asleep",
            samples: displayedVitals,
            sleep: displayedSleep,
            metric: .respiratoryRate,
            unit: NSLocalizedString("breaths/min", comment: "Respiratory rate unit"),
            tint: InnerStyle.mint
        )
        .padding(17)
        .background(InnerStyle.cardBackground())
    }

    private var heartRateCard: some View {
        SleepVitalTimelineChart(
            title: "Heart rate during sleep",
            subtitle: "Measurements recorded while asleep",
            samples: displayedVitals,
            sleep: displayedSleep,
            metric: .heartRate,
            unit: "bpm",
            tint: InnerStyle.lavender
        )
        .padding(17)
        .background(InnerStyle.cardBackground())
    }

    private var stageCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            InnerSectionTitle(title: "Sleep stages", subtitle: "Time recorded in each stage")
            GeometryReader { proxy in
                HStack(spacing: 3) {
                    ForEach(stages.filter { $0.duration > 0 }) { stage in
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(stage.color)
                            .frame(width: max(4, proxy.size.width * CGFloat(stage.duration / max(displayedSleep.timeInBed, 1))))
                    }
                }
            }
            .frame(height: 13)
            ForEach(stages) { stage in
                HStack(spacing: 10) {
                    Circle().fill(stage.color).frame(width: 8, height: 8)
                    Text(LocalizedStringKey(stage.id)).font(.system(size: 13, weight: .medium)).foregroundStyle(InnerStyle.primaryText.opacity(0.9))
                    Spacer()
                    Text(duration(stage.duration)).font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(InnerStyle.primaryText)
                    Text(percent(stage.duration)).font(.system(size: 11)).foregroundStyle(InnerStyle.muted).frame(width: 42, alignment: .trailing)
                }
            }
        }
        .padding(17).background(InnerStyle.cardBackground())
    }

    private var timingCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            InnerSectionTitle(title: "Sleep timing", subtitle: "Compared with your recent sleep schedule")
            HStack(alignment: .center) {
                timingItem(title: "USUAL BEDTIME", value: averageBedtime?.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale)) ?? "—", icon: "moon.fill")
                Spacer()
                timingItem(title: "THIS SLEEP", value: displayedSleep.startDate?.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale)) ?? "—", icon: "bed.double.fill")
            }
            if let difference = bedtimeDifference {
                Text(bedtimeDifferenceText(difference))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(InnerStyle.muted)
            }
            Divider().overlay(InnerStyle.primaryText.opacity(0.08))
            HStack {
                Text("Last wake-up")
                Spacer()
                Text(displayedSleep.endDate?.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale)) ?? "—").monospacedDigit()
            }.font(.system(size: 12)).foregroundStyle(InnerStyle.muted)
        }
        .padding(17).background(InnerStyle.cardBackground())
    }

    private var averageBedtime: Date? {
        let dates: [Date] = recentSleepHistory.compactMap { $0.startDate }
        guard !dates.isEmpty else { return nil }

        var sineTotal: Double = 0
        var cosineTotal: Double = 0
        let fullDay: Double = 86_400
        let fullCircle: Double = 2 * Double.pi

        for date in dates {
            let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
            let hour = Double(components.hour ?? 0)
            let minute = Double(components.minute ?? 0)
            let second = Double(components.second ?? 0)
            let secondsFromMidnight: Double = hour * 3_600 + minute * 60 + second
            let angle: Double = secondsFromMidnight / fullDay * fullCircle
            sineTotal += sin(angle)
            cosineTotal += cos(angle)
        }

        let sampleCount = Double(dates.count)
        let meanSine: Double = sineTotal / sampleCount
        let meanCosine: Double = cosineTotal / sampleCount
        var meanAngle: Double = atan2(meanSine, meanCosine)
        if meanAngle < 0 { meanAngle += fullCircle }

        let meanSeconds: Double = meanAngle / fullCircle * fullDay
        let today = Calendar.current.startOfDay(for: Date())
        return today.addingTimeInterval(meanSeconds)
    }

    private var bedtimeDifference: TimeInterval? {
        guard let usualBedtime = averageBedtime,
              let currentBedtime = displayedSleep.startDate else { return nil }

        let currentSeconds = secondsSinceMidnight(for: currentBedtime)
        let usualSeconds = secondsSinceMidnight(for: usualBedtime)
        var difference: TimeInterval = currentSeconds - usualSeconds
        let halfDay: TimeInterval = 43_200
        let fullDay: TimeInterval = 86_400

        if difference > halfDay { difference -= fullDay }
        if difference < -halfDay { difference += fullDay }
        return difference
    }

    private func secondsSinceMidnight(for date: Date) -> TimeInterval {
        let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        let hour = TimeInterval(components.hour ?? 0)
        let minute = TimeInterval(components.minute ?? 0)
        let second = TimeInterval(components.second ?? 0)
        let hourSeconds = hour * 3_600
        let minuteSeconds = minute * 60
        return hourSeconds + minuteSeconds + second
    }

    private func bedtimeDifferenceText(_ difference: TimeInterval) -> String {
        let minutes = Int(abs(difference) / 60)
        let hours = minutes / 60
        let remainder = minutes % 60
        let amount = hours > 0 ? "\(hours) h \(remainder) min" : "\(remainder) min"
        return difference >= 0 ? "You fell asleep \(amount) later than usual." : "You fell asleep \(amount) earlier than usual."
    }

    private var explanation: some View {
        Text("The INNER sleep score is an estimate based on sleep duration, continuity and recorded stage data. It is not a medical assessment or an Apple Health score. Sleep stages may be unavailable if your device did not record them.")
            .font(.system(size: 11)).foregroundStyle(InnerStyle.muted).lineSpacing(4)
            .padding(.horizontal, 2)
    }

    private var scoreDescription: String {
        guard let score = displayedSleep.score else { return "Not enough sleep data to estimate a score." }
        switch score {
        case 85...: return "A strong night by INNER’s duration and continuity estimate."
        case 70..<85: return "A fairly balanced night. Your duration and continuity leave some room to improve."
        case 50..<70: return "Your sleep was shorter or more interrupted than the target used by this estimate."
        default: return "Your recorded sleep was limited or fragmented. Look at the details below for context."
        }
    }

    private func metric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(LocalizedStringKey(title)).font(.system(size: 8, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
            Text(value).font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func timingItem(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Label(LocalizedStringKey(title), systemImage: icon).font(.system(size: 9, weight: .bold)).tracking(0.8).foregroundStyle(InnerStyle.muted)
            Text(value).font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
        }
    }

    private func duration(_ value: TimeInterval) -> String {
        let minutes = max(0, Int(value / 60))
        return "\(minutes / 60)h \(minutes % 60)m"
    }

    private func percent(_ value: TimeInterval) -> String {
        guard displayedSleep.timeInBed > 0 else { return "—" }
        return "\(Int((value / displayedSleep.timeInBed * 100).rounded()))%"
    }
}
