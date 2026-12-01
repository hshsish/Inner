import SwiftUI

struct InsightsView: View {
    @Environment(\.locale) private var appLocale
    private let container: AppContainer
    @State private var insights: [Insight] = []
    @State private var checkInDaysInLastWeek = 0
    @State private var weeklyCheckIns: [DailyCheckIn] = []
    @State private var weeklyFactorEntries: [FactorEntry] = []
    @State private var weeklyHealthSnapshots: [HealthSnapshot] = []
    @State private var factorComparisons: [(factor: CheckInTag, metric: String, withFactor: Double, withoutFactor: Double, days: Int)] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    init(container: AppContainer) {
        self.container = container
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    explanationCard
                    weeklyProgressCard
                    weeklyReportCard
                    factorJournalCard
                    factorAnalysisSection

                    if isLoading && insights.isEmpty {
                        ProgressView().tint(InnerStyle.lavender).frame(maxWidth: .infinity, minHeight: 150)
                    } else if let errorMessage, insights.isEmpty {
                        errorCard(errorMessage)
                    } else if insights.isEmpty {
                        emptyState
                    } else {
                        insightsSummary
                        VStack(alignment: .leading, spacing: 13) {
                            let early = insights.filter { $0.sampleCount < 15 }
                            let sustained = insights.filter { $0.sampleCount >= 15 }
                            if !early.isEmpty {
                                InnerSectionTitle(title: "Early patterns", subtitle: "Promising signals that need more data")
                                ForEach(early) { insight in InsightCard(insight: insight) }
                            }
                            if !sustained.isEmpty {
                                InnerSectionTitle(title: "Consistent patterns", subtitle: "Signals supported by 15 or more matching days")
                                ForEach(sustained) { insight in InsightCard(insight: insight) }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 36)
            }
            .background(InnerStyle.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { await load() }
        }
        .task { await load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("PERSONAL DISCOVERIES")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(2.5).foregroundStyle(InnerStyle.lavender)
            Text("Insights")
                .font(.system(size: 32, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text("Small connections. A clearer picture of you.")
                .font(.system(size: 14)).foregroundStyle(InnerStyle.muted)
        }
    }

    private var explanationCard: some View {
        HStack(alignment: .top, spacing: 13) {
            Image(systemName: "sparkles")
                .font(.system(size: 18, weight: .medium)).foregroundStyle(InnerStyle.lavender)
                .frame(width: 40, height: 40).background(InnerStyle.lavender.opacity(0.13), in: Circle())
            VStack(alignment: .leading, spacing: 5) {
                Text("Patterns, not predictions")
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                Text("INNER looks for recurring relationships in your data. A connection doesn’t mean that one thing causes another.")
                    .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            }
        }
        .padding(16).background(InnerStyle.cardBackground())
    }

    private var weeklyProgressCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your last 7 days")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(InnerStyle.primaryText)
                    Text("Days with a check-in")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(InnerStyle.lavender)
                }
                Spacer()
                Text("\(checkInDaysInLastWeek)/7")
                    .font(.system(size: 23, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(InnerStyle.primaryText)
            }

            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { day in
                    Capsule()
                        .fill(day < checkInDaysInLastWeek ? InnerStyle.lavender : InnerStyle.primaryText.opacity(0.10))
                        .frame(height: 7)
                }
            }

            Text("Record your mood, energy and stress each day to build a more complete picture. Each insight also needs matching Apple Health data for the metric it compares.")
                .font(.system(size: 11))
                .foregroundStyle(InnerStyle.muted)
                .lineSpacing(3)
        }
        .padding(16)
        .background(InnerStyle.cardBackground())
    }

    private var weeklyReportCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("WEEKLY REFLECTION", systemImage: "calendar.badge.clock")
                    .font(.system(size: 10, weight: .bold)).tracking(1.5).foregroundStyle(InnerStyle.mint)
                Spacer()
                Text("7 DAYS").font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
            }
            Text("Your week, in perspective")
                .font(.system(size: 19, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text(weeklyReflection)
                .font(.system(size: 13)).foregroundStyle(InnerStyle.muted).lineSpacing(4)
            HStack(spacing: 9) {
                weeklyMetric(title: "Mood", value: averageValue(weeklyCheckIns.flatMap { [$0.morningMood?.rawValue, $0.eveningMood?.rawValue].compactMap { $0 } }))
                weeklyMetric(title: "Energy", value: averageValue(weeklyCheckIns.flatMap { [$0.morningEnergy?.rawValue, $0.eveningEnergy?.rawValue].compactMap { $0 } }))
                weeklyMetric(title: "Stress", value: averageValue(weeklyCheckIns.flatMap { [$0.morningStress?.rawValue, $0.eveningStress?.rawValue].compactMap { $0 } }))
            }
            HStack(spacing: 9) {
                weeklyMetric(title: "Sleep", value: averageDuration(weeklyHealthSnapshots.compactMap { $0.sleep?.duration }))
                weeklyMetric(title: "HRV", value: averageHealth(weeklyHealthSnapshots.compactMap(\.hrv), suffix: " ms"))
                weeklyMetric(title: "Resting HR", value: averageHealth(weeklyHealthSnapshots.compactMap(\.restingHeartRate), suffix: " bpm"))
            }
            Text(weeklyTrendSummary)
                .font(.system(size: 11, weight: .medium)).foregroundStyle(InnerStyle.lavender).lineSpacing(3)
            HStack(spacing: 9) {
                weeklyMetric(title: "Cigarettes", value: "\(weeklyTotal(for: .smoking).formatted(.number.precision(.fractionLength(0))))")
                weeklyMetric(title: "Alcohol", value: "\(weeklyTotal(for: .alcohol).formatted(.number.precision(.fractionLength(0...1))))")
            }
            Text("This week: \(weeklyTotal(for: .smoking).formatted(.number.precision(.fractionLength(0)))) cigarettes · \(weeklyTotal(for: .alcohol).formatted(.number.precision(.fractionLength(0...1)))) drinks recorded across \(daysWithEntries(for: .smoking)) smoking days and \(daysWithEntries(for: .alcohol)) drinking days.")
                .font(.system(size: 10, weight: .medium)).foregroundStyle(InnerStyle.mint)
            Text("You also logged \(weeklyFactorEntries.count) daily factors this week.")
                .font(.system(size: 10, weight: .medium)).foregroundStyle(InnerStyle.mint)
            Text("Based on your saved check-ins and Journal entries. More entries make this reflection more representative.")
                .font(.system(size: 10)).foregroundStyle(InnerStyle.muted.opacity(0.85))
        }
        .padding(17).frame(maxWidth: .infinity, alignment: .leading).background(InnerStyle.cardBackground())
    }

    private var factorJournalCard: some View {
        let allFactors = weeklyCheckIns.flatMap(\.tags) + weeklyFactorEntries.map(\.factor)
        let counts = Dictionary(grouping: allFactors, by: { $0 }).mapValues(\.count)
        let top = counts.sorted { $0.value > $1.value }.prefix(4)
        return VStack(alignment: .leading, spacing: 12) {
            Label("DAILY FACTORS", systemImage: "leaf")
                .font(.system(size: 10, weight: .bold)).tracking(1.5).foregroundStyle(InnerStyle.lavender)
            Text("What shaped your days?")
                .font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text("Factors logged throughout the day are included alongside your check-in tags, giving your weekly summary a fuller picture.")
                .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            if top.isEmpty {
                Text("No factors recorded this week yet. Add coffee, activity, rest or other moments anytime from the Journal tab.")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(InnerStyle.muted).padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading).background(InnerStyle.lavender.opacity(0.08), in: RoundedRectangle(cornerRadius: 13))
            } else {
                ForEach(Array(top), id: \.key.rawValue) { tag, count in
                    HStack {
                        Text(LocalizedStringKey(factorTitle(tag))).font(.system(size: 12, weight: .medium)).foregroundStyle(InnerStyle.primaryText)
                        Spacer()
                        Text("\(count) logs").font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.lavender)
                    }
                }
            }
        }
        .padding(17).frame(maxWidth: .infinity, alignment: .leading).background(InnerStyle.cardBackground())
    }

    private var factorAnalysisSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            InnerSectionTitle(title: "Factors & how you feel", subtitle: "A comparison of days with and without a logged factor")
            if factorComparisons.isEmpty {
                Text("Log a factor on several different days. Once there is enough data, INNER can compare your average mood, energy and stress on days with and without it.")
                    .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
                    .padding(15).frame(maxWidth: .infinity, alignment: .leading).background(InnerStyle.cardBackground())
            } else {
                ForEach(factorComparisons.indices, id: \.self) { index in
                    let item = factorComparisons[index]
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(LocalizedStringKey(factorTitle(item.factor))).font(.system(size: 14, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                            Spacer()
                            Text("\(item.days) DAYS WITH").font(.system(size: 9, weight: .bold)).tracking(0.8).foregroundStyle(InnerStyle.lavender)
                        }
                        HStack {
                            comparisonValue(title: "With factor", value: item.withFactor)
                            comparisonValue(title: "Without", value: item.withoutFactor)
                            comparisonValue(title: item.metric, value: item.withFactor - item.withoutFactor, signed: true)
                        }
                    }.padding(15).background(InnerStyle.cardBackground())
                }
            }
        }
    }

    private func comparisonValue(title: String, value: Double, signed: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(LocalizedStringKey(title)).font(.system(size: 9)).foregroundStyle(InnerStyle.muted)
            Text(value.formatted(.number.precision(.fractionLength(1))))
                .font(.system(size: 16, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(signed ? InnerStyle.mint : InnerStyle.primaryText)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func weeklyTotal(for factor: CheckInTag) -> Double {
        weeklyFactorEntries.filter { $0.factor == factor }.compactMap(\.amount).reduce(0, +)
    }

    private func daysWithEntries(for factor: CheckInTag) -> Int {
        Set(weeklyFactorEntries.filter { $0.factor == factor }.map { Calendar.current.startOfDay(for: $0.occurredAt) }).count
    }

    private var weeklyReflection: LocalizedStringKey {
        guard !weeklyCheckIns.isEmpty else { return "Your weekly reflection will appear here as you record mood, energy and stress. A few quick check-ins are enough to start seeing your own rhythm." }
        let days = checkInDaysInLastWeek
        if days < 3 { return "You recorded \(days) of the last 7 days. Keep adding a short check-in — as your history grows, INNER can show a more useful picture of what affects your wellbeing." }
        return "You checked in on \(days) of the last 7 days. Your mood, energy and stress averages below summarize the entries you recorded. Add daily factors to give these changes more context."
    }

    private func weeklyMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(LocalizedStringKey(title)).font(.system(size: 10, weight: .medium)).foregroundStyle(InnerStyle.muted)
            Text(value).font(.system(size: 20, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(InnerStyle.primaryText)
            Text("/ 5").font(.system(size: 9)).foregroundStyle(InnerStyle.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(11)
        .background(InnerStyle.lavender.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))
    }

    private func averageValue(_ values: [Int]) -> String {
        guard !values.isEmpty else { return "—" }
        return (Double(values.reduce(0, +)) / Double(values.count)).formatted(.number.precision(.fractionLength(1)))
    }

    private func averageHealth(_ values: [Double], suffix: String) -> String {
        guard !values.isEmpty else { return "—" }
        return (values.reduce(0, +) / Double(values.count)).formatted(.number.precision(.fractionLength(0...1))) + suffix
    }

    private func averageDuration(_ values: [TimeInterval]) -> String {
        guard !values.isEmpty else { return "—" }
        let minutes = Int((values.reduce(0, +) / Double(values.count) / 60).rounded())
        return "\(minutes / 60)h \(minutes % 60)m"
    }

    private var weeklyTrendSummary: String {
        let sleep = weeklyHealthSnapshots.compactMap { $0.sleep?.duration }
        let hrv = weeklyHealthSnapshots.compactMap(\.hrv)
        let resting = weeklyHealthSnapshots.compactMap(\.restingHeartRate)
        let parts = [
            sleep.isEmpty ? nil : "Average sleep: \(averageDuration(sleep))",
            hrv.isEmpty ? nil : "Average HRV: \(averageHealth(hrv, suffix: " ms"))",
            resting.isEmpty ? nil : "Average resting heart rate: \(averageHealth(resting, suffix: " bpm"))"
        ].compactMap { $0 }
        return parts.isEmpty ? "Health trends will appear when Apple Health data is available for this week." : parts.joined(separator: " · ")
    }

    private func factorTitle(_ tag: CheckInTag) -> String {
        switch tag {
        case .work: return "Work"
        case .exercise: return "Exercise"
        case .social: return "Social time"
        case .relax: return "Rest & relaxation"
        case .poorSleep: return "Poor sleep"
        case .caffeine: return "Caffeine"
        case .outdoors: return "Time outdoors"
        case .mindfulness: return "Mindfulness"
        case .alcohol: return "Alcohol"
        case .illness: return "Feeling unwell"
        case .screenTime: return "Screen time"
        case .other: return "Other"
        case .water: return "Water"
        case .daylight: return "Daylight"
        case .smoking: return "Smoking"
        }
    }

    private var insightsSummary: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform.path.ecg").font(.system(size: 18)).foregroundStyle(InnerStyle.mint)
                .frame(width: 42, height: 42).background(InnerStyle.mint.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text("\(insights.count) personal pattern\(insights.count == 1 ? "" : "s")")
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                Text("Updated from your available data")
                    .font(.system(size: 11)).foregroundStyle(InnerStyle.muted)
            }
            Spacer()
            Image(systemName: "checkmark.seal.fill").foregroundStyle(InnerStyle.mint.opacity(0.8))
        }
        .padding(16).background(InnerStyle.cardBackground())
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                Circle().fill(InnerStyle.lavender.opacity(0.09)).frame(width: 76, height: 76)
                Image(systemName: "sparkles").font(.system(size: 29, weight: .light)).foregroundStyle(InnerStyle.lavender)
            }
            Text("We’re getting to know your rhythm")
                .font(.system(size: 19, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text("INNER compares days where both measurements are available. A pattern needs at least 7 matching days; stronger signals need 15 or more. Keep syncing Apple Health and recording check-ins so sleep, HRV, activity and your daily feelings can be compared.")
                .font(.system(size: 13)).foregroundStyle(InnerStyle.muted).lineSpacing(4)
            HStack(spacing: 7) {
                Image(systemName: "calendar").foregroundStyle(InnerStyle.lavender)
                Text("At least 7 matching days are needed for an early pattern")
                    .foregroundStyle(InnerStyle.muted)
            }
            .font(.system(size: 11, weight: .medium)).padding(.top, 3)
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading).background(InnerStyle.cardBackground())
    }

    private func errorCard(_ message: String) -> some View {
        VStack(spacing: 10) {
            Text("Insights aren’t available right now").font(.headline).foregroundStyle(InnerStyle.primaryText)
            Text(message).font(.caption).foregroundStyle(InnerStyle.muted).multilineTextAlignment(.center)
            Button("Try again") { Task { await load() } }.tint(InnerStyle.lavender)
        }
        .padding(22).frame(maxWidth: .infinity).background(InnerStyle.cardBackground())
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            let weekStart = calendar.date(byAdding: .day, value: -6, to: today) ?? today
            let recentCheckIns = try await container.checkInRepository.fetch(
                in: DateRange(start: weekStart, end: Date())
            )
            weeklyCheckIns = recentCheckIns
            weeklyFactorEntries = try await container.factorEntryRepository.fetch(from: weekStart, through: Date())
            weeklyHealthSnapshots = (try? await container.healthRepository.fetch(in: DateRange(start: weekStart, end: Date()))) ?? []
            checkInDaysInLastWeek = Set(recentCheckIns.compactMap { checkIn -> Date? in
                let hasEntry = checkIn.morningMood != nil || checkIn.morningEnergy != nil || checkIn.morningStress != nil ||
                    checkIn.eveningMood != nil || checkIn.eveningEnergy != nil || checkIn.eveningStress != nil
                return hasEntry ? calendar.startOfDay(for: checkIn.date) : nil
            }).count

            let monthStart = calendar.date(byAdding: .day, value: -29, to: today) ?? today
            let monthCheckIns = try await container.checkInRepository.fetch(in: DateRange(start: monthStart, end: Date()))
            let monthFactors = try await container.factorEntryRepository.fetch(from: monthStart, through: Date())
            factorComparisons = makeFactorComparisons(checkIns: monthCheckIns, factors: monthFactors, calendar: calendar)

            let fetched = try await container.insightRepository.fetchLatest(limit: 100)
            // Ignore expired records and keep only the newest item in each category.
            let active = fetched.filter { insight in
                guard let expiresAt = insight.expiresAt else { return true }
                return expiresAt > Date()
            }
            var newestByType: [InsightType: Insight] = [:]
            for insight in active.sorted(by: { $0.generatedAt > $1.generatedAt }) {
                if newestByType[insight.type] == nil {
                    newestByType[insight.type] = insight
                }
            }
            insights = newestByType.values.sorted { $0.generatedAt > $1.generatedAt }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func makeFactorComparisons(checkIns: [DailyCheckIn], factors: [FactorEntry], calendar: Calendar) -> [(factor: CheckInTag, metric: String, withFactor: Double, withoutFactor: Double, days: Int)] {
        func dayValues(_ checkIn: DailyCheckIn, _ metric: String) -> Double? {
            let values: [Int]
            switch metric {
            case "Mood": values = [checkIn.morningMood?.rawValue, checkIn.eveningMood?.rawValue].compactMap { $0 }
            case "Energy": values = [checkIn.morningEnergy?.rawValue, checkIn.eveningEnergy?.rawValue].compactMap { $0 }
            default: values = [checkIn.morningStress?.rawValue, checkIn.eveningStress?.rawValue].compactMap { $0 }
            }
            guard !values.isEmpty else { return nil }
            return Double(values.reduce(0, +)) / Double(values.count)
        }
        let checkInsByDay = Dictionary(uniqueKeysWithValues: checkIns.map { (calendar.startOfDay(for: $0.date), $0) })
        var results: [(factor: CheckInTag, metric: String, withFactor: Double, withoutFactor: Double, days: Int)] = []
        for factor in CheckInTag.allCases {
            let daysWith = Set(factors.filter { $0.factor == factor }.map { calendar.startOfDay(for: $0.occurredAt) })
            guard daysWith.count >= 3 else { continue }
            for metric in ["Mood", "Energy", "Stress"] {
                let withValues = checkInsByDay.compactMap { day, checkIn in daysWith.contains(day) ? dayValues(checkIn, metric) : nil }
                let withoutValues = checkInsByDay.compactMap { day, checkIn in !daysWith.contains(day) ? dayValues(checkIn, metric) : nil }
                guard withValues.count >= 3, withoutValues.count >= 3 else { continue }
                let withAverage = withValues.reduce(0, +) / Double(withValues.count)
                let withoutAverage = withoutValues.reduce(0, +) / Double(withoutValues.count)
                results.append((factor, metric, withAverage, withoutAverage, withValues.count))
            }
        }
        return results.sorted { abs($0.withFactor - $0.withoutFactor) > abs($1.withFactor - $1.withoutFactor) }.prefix(4).map { $0 }
    }
}

private struct InsightCard: View {
    @Environment(\.locale) private var appLocale
    let insight: Insight

    private var tint: Color {
        switch insight.strength {
        case .strong: return InnerStyle.mint
        case .moderate: return InnerStyle.lavender
        case .weak: return InnerStyle.peach
        }
    }

    private var strengthTitle: String {
        switch insight.strength {
        case .strong: return "STRONG SIGNAL"
        case .moderate: return "MODERATE SIGNAL"
        case .weak: return "EARLY SIGNAL"
        }
    }

    private var title: String {
        switch insight.type {
        case .sleepMood: return "Sleep & mood"
        case .sleepEnergy: return "Sleep & energy"
        case .sleepStress: return "Sleep & stress"
        case .hrvMood: return "HRV & mood"
        case .hrvEnergy: return "HRV & energy"
        case .activityMood: return "Activity & mood"
        case .activityEnergy: return "Activity & energy"
        case .restingHeartRateEnergy: return "Resting heart rate & energy"
        case .exerciseMood: return "Exercise & mood"
        case .exerciseStress: return "Exercise & stress"
        case .tagRelationship: return "Daily habits & feelings"
        }
    }

    private var relationshipText: String {
        guard let coefficient = insight.pattern.correlationCoefficient else {
            return "A difference appeared between your recorded groups."
        }
        if coefficient >= 0.25 { return "These two measures tended to move in the same direction." }
        if coefficient <= -0.25 { return "When one measure was higher, the other tended to be lower." }
        return "No clear direction appeared in this relationship."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(LocalizedStringKey(strengthTitle), systemImage: "sparkle")
                    .font(.system(size: 9, weight: .bold)).tracking(1.1).foregroundStyle(tint)
                Spacer()
                Text("\(insight.sampleCount) DAYS")
                    .font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
            }
            Text(LocalizedStringKey(title)).font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text(LocalizedStringKey(relationshipText)).font(.system(size: 13)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            if let coefficient = insight.pattern.correlationCoefficient {
                HStack(spacing: 8) {
                    Text("CORRELATION").font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
                    Spacer()
                    Text(coefficient.formatted(.number.precision(.fractionLength(2))))
                        .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(tint)
                }
            }
            HStack(spacing: 3) {
                Text("Updated")
                Text(insight.generatedAt.formatted(.dateTime.locale(appLocale).month(.abbreviated).day()))
            }
            .font(.system(size: 10)).foregroundStyle(InnerStyle.muted.opacity(0.8))
        }
        .padding(17).frame(maxWidth: .infinity, alignment: .leading).background(InnerStyle.cardBackground())
    }
}
