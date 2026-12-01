import SwiftUI
import Charts

struct HistoryView: View {
    @Environment(\.locale) private var appLocale
    private let container: AppContainer
    @State private var viewModel: HistoryViewModel

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(initialValue: HistoryViewModel(
            healthRepository: container.healthRepository,
            checkInRepository: container.checkInRepository,
            healthKitService: container.healthKitService,
            dateProvider: container.dateProvider
        ))
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 25) {
                    header
                    periodSelector

                    if viewModel.isLoading && viewModel.days.isEmpty {
                        loadingView
                    } else if let error = viewModel.errorMessage, viewModel.days.isEmpty {
                        errorView(error)
                    } else if viewModel.days.isEmpty {
                        emptyView
                    } else {
                        bodyAveragesSection
                        sleepHistorySection
                        hrvHistorySection
                        restingHeartRateHistorySection
                        heartRateHistorySection
                        respiratoryHistorySection
                        stepsHistorySection
                        energyHistorySection
                        moodSection
                        energySection
                        stressSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 36)
            }
            .background(InnerStyle.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { await viewModel.load() }
        }
        .task { await viewModel.load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("YOUR JOURNEY")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(2.8)
                .foregroundStyle(InnerStyle.lavender)
            Text("History")
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .foregroundStyle(InnerStyle.primaryText)
            Text("Notice the patterns in how you feel.")
                .font(.system(size: 14))
                .foregroundStyle(InnerStyle.muted)
        }
    }

    private var periodSelector: some View {
        HStack(spacing: 5) {
            ForEach(HistoryPeriod.allCases, id: \.self) { period in
                let selected = viewModel.period == period
                Button {
                    Task { await viewModel.select(period) }
                } label: {
                    Text(LocalizedStringKey(period.title))
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(selected ? InnerStyle.background : InnerStyle.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background {
                            Capsule().fill(selected ? InnerStyle.lavender : InnerStyle.primaryText.opacity(0.045))
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(5)
        .background(Capsule().fill(InnerStyle.surface))
    }

    private var overview: some View {
        HStack(spacing: 0) {
            overviewValue(title: "MOOD", value: average(viewModel.days.compactMap(\.mood)), tint: InnerStyle.lavender)
            Rectangle().fill(InnerStyle.primaryText.opacity(0.08)).frame(width: 1, height: 38)
            overviewValue(title: "ENERGY", value: average(viewModel.days.compactMap(\.energy)), tint: InnerStyle.peach)
            Rectangle().fill(InnerStyle.primaryText.opacity(0.08)).frame(width: 1, height: 38)
            overviewValue(title: "STRESS", value: average(viewModel.days.compactMap(\.stress)), tint: InnerStyle.blue)
        }
        .padding(.vertical, 17)
        .background(InnerStyle.cardBackground())
    }

    private func overviewValue(title: String, value: Double?, tint: Color) -> some View {
        VStack(spacing: 5) {
            Text(LocalizedStringKey(title)).font(.system(size: 9, weight: .bold)).tracking(1.4).foregroundStyle(InnerStyle.muted)
            Text(value.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "—")
                .font(.system(size: 23, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity)
    }

    private var moodSection: some View {
        metricCard(title: "Mood", subtitle: "Your emotional check-ins", color: InnerStyle.lavender, value: average(viewModel.days.compactMap(\.mood)), summary: trendSummary(viewModel.days.compactMap(\.mood))) {
            LineChart(days: viewModel.days, value: \.mood, color: InnerStyle.lavender, domain: 1...5)
        }
    }

    private var energySection: some View {
        metricCard(title: "Energy", subtitle: "Your energy through the days", color: InnerStyle.peach, value: average(viewModel.days.compactMap(\.energy)), summary: trendSummary(viewModel.days.compactMap(\.energy))) {
            LineChart(days: viewModel.days, value: \.energy, color: InnerStyle.peach, domain: 1...5)
        }
    }

    private var stressSection: some View {
        metricCard(title: "Stress", subtitle: "Your reported stress level", color: InnerStyle.blue, value: average(viewModel.days.compactMap(\.stress)), summary: trendSummary(viewModel.days.compactMap(\.stress))) {
            LineChart(days: viewModel.days, value: \.stress, color: InnerStyle.blue, domain: 1...5)
        }
    }

    private func metricCard<Content: View>(title: String, subtitle: String, color: Color, value: Double?, summary: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(LocalizedStringKey(title)).font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                    Text(LocalizedStringKey(subtitle)).font(.system(size: 12)).foregroundStyle(InnerStyle.muted)
                }
                Spacer()
                Text(value.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "—")
                    .font(.system(size: 22, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(color)
            }
            content().frame(height: 142)
            if let summary {
                Text(LocalizedStringKey(summary)).font(.system(size: 12, weight: .medium)).foregroundStyle(InnerStyle.muted)
            }
        }
        .padding(18)
        .background(InnerStyle.cardBackground())
    }

    private var sleepHistorySection: some View {
        metricCard(title: "Sleep", subtitle: "Total sleep duration by night", color: InnerStyle.lavender, value: average(viewModel.days.compactMap { $0.sleepDuration.map { $0 / 3600 } }), summary: trendSummary(viewModel.days.compactMap { $0.sleepDuration.map { $0 / 3600 } })) {
            LineChart(days: viewModel.days, value: { $0.sleepDuration.map { $0 / 3600 } }, color: InnerStyle.lavender, domain: metricDomain(viewModel.days.compactMap { $0.sleepDuration.map { $0 / 3600 } }))
        }
    }

    private var hrvHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricCard(title: "HRV", subtitle: "Daily median · milliseconds", color: InnerStyle.mint, value: average(viewModel.days.compactMap(\.hrv)), summary: trendSummary(viewModel.days.compactMap(\.hrv))) {
                LineChart(days: viewModel.days, value: \.hrv, color: InnerStyle.mint, domain: metricDomain(viewModel.days.compactMap(\.hrv)))
            }
            timePatternSection(metric: .hrv, title: "HRV", unit: "ms", tint: InnerStyle.mint)
        }
    }

    private var restingHeartRateHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricCard(title: "Resting heart rate", subtitle: "Daily median · bpm", color: InnerStyle.peach, value: average(viewModel.days.compactMap(\.restingHeartRate)), summary: trendSummary(viewModel.days.compactMap(\.restingHeartRate))) {
                LineChart(days: viewModel.days, value: \.restingHeartRate, color: InnerStyle.peach, domain: metricDomain(viewModel.days.compactMap(\.restingHeartRate)))
            }
            timePatternSection(metric: .restingHeartRate, title: "Resting heart rate", unit: "bpm", tint: InnerStyle.peach)
        }
    }

    private var heartRateHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricCard(title: "Heart rate", subtitle: "Daily median · bpm", color: InnerStyle.peach, value: average(viewModel.days.compactMap(\.heartRate)), summary: trendSummary(viewModel.days.compactMap(\.heartRate))) {
                LineChart(days: viewModel.days, value: \.heartRate, color: InnerStyle.peach, domain: metricDomain(viewModel.days.compactMap(\.heartRate)))
            }
            timePatternSection(metric: .heartRate, title: "Heart rate", unit: "bpm", tint: InnerStyle.peach)
        }
    }

    private var respiratoryHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricCard(title: "Respiratory rate", subtitle: NSLocalizedString("Daily median · breaths/min", comment: "Respiratory rate chart subtitle"), color: InnerStyle.blue, value: average(viewModel.days.compactMap(\.respiratoryRate)), summary: trendSummary(viewModel.days.compactMap(\.respiratoryRate))) {
                LineChart(days: viewModel.days, value: \.respiratoryRate, color: InnerStyle.blue, domain: metricDomain(viewModel.days.compactMap(\.respiratoryRate)))
            }
            timePatternSection(metric: .respiratoryRate, title: "Respiratory rate", unit: NSLocalizedString("breaths/min", comment: "Respiratory rate unit"), tint: InnerStyle.blue)
        }
    }

    private var stepsHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricCard(title: "Steps", subtitle: "Daily total", color: InnerStyle.blue, value: average(viewModel.days.compactMap { $0.steps.map(Double.init) }), summary: trendSummary(viewModel.days.compactMap { $0.steps.map(Double.init) })) {
                LineChart(days: viewModel.days, value: { $0.steps.map(Double.init) }, color: InnerStyle.blue, domain: metricDomain(viewModel.days.compactMap { $0.steps.map(Double.init) }))
            }
            timePatternSection(metric: .steps, title: "Steps", unit: "steps", tint: InnerStyle.blue)
        }
    }

    private var energyHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricCard(title: "Active energy", subtitle: "Daily total · kcal", color: InnerStyle.peach, value: average(viewModel.days.compactMap(\.activeEnergy)), summary: trendSummary(viewModel.days.compactMap(\.activeEnergy))) {
                LineChart(days: viewModel.days, value: \.activeEnergy, color: InnerStyle.peach, domain: metricDomain(viewModel.days.compactMap(\.activeEnergy)))
            }
            timePatternSection(metric: .activeEnergy, title: "Active energy", unit: "kcal", tint: InnerStyle.peach)
        }
    }

    private func metricDomain(_ values: [Double]) -> ClosedRange<Double> {
        guard let minimum = values.min(), let maximum = values.max() else { return 0...1 }
        let padding = max((maximum - minimum) * 0.18, max(abs(maximum) * 0.05, 1))
        return max(0, minimum - padding)...(maximum + padding)
    }

    private var bodyAveragesSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            InnerSectionTitle(title: "Body metrics · averages", subtitle: "Average values for the selected period")
            VStack(spacing: 0) {
                healthRow(title: "HRV", icon: "waveform.path.ecg", tint: InnerStyle.mint, value: average(viewModel.days.compactMap(\.hrv)), unit: "ms")
                rowDivider
                healthRow(title: "Resting heart rate", icon: "heart.fill", tint: InnerStyle.peach, value: average(viewModel.days.compactMap(\.restingHeartRate)), unit: "bpm")
                rowDivider
                healthRow(title: "Heart rate", icon: "heart", tint: InnerStyle.peach, value: average(viewModel.days.compactMap(\.heartRate)), unit: "bpm")
                rowDivider
                healthRow(title: "Respiratory rate", icon: "wind", tint: InnerStyle.lavender, value: average(viewModel.days.compactMap(\.respiratoryRate)), unit: NSLocalizedString("breaths/min", comment: "Respiratory rate unit"))
                rowDivider
                healthRow(title: "Steps", icon: "figure.walk", tint: InnerStyle.blue, value: average(viewModel.days.compactMap { $0.steps.map(Double.init) }), unit: "", digits: 0)
                rowDivider
                healthRow(title: "Active energy", icon: "flame", tint: InnerStyle.peach, value: average(viewModel.days.compactMap(\.activeEnergy)), unit: "kcal")
            }
            .padding(.horizontal, 15)
            .background(InnerStyle.cardBackground())
        }
    }

    private func timePatternSection(metric: TimedHealthMetric, title: String, unit: String, tint: Color) -> some View {
        let samples = viewModel.timedSamples.filter { $0.metric == metric }
        let calendar = Calendar.current
        let byWindowAndDay = Dictionary(grouping: samples) { sample in
            calendar.component(.hour, from: sample.date) / 4
        }.mapValues { windowSamples in
            Dictionary(grouping: windowSamples) { calendar.startOfDay(for: $0.date) }
        }
        let isAccumulatedMetric = metric == .steps || metric == .activeEnergy
        let windows = (0..<6).compactMap { slot -> (Int, Double, Int, Int)? in
            guard let dayGroups = byWindowAndDay[slot], !dayGroups.isEmpty else { return nil }
            let dailyValues = dayGroups.values.compactMap { daySamples -> Double? in
                guard !daySamples.isEmpty else { return nil }
                if isAccumulatedMetric {
                    return daySamples.reduce(0) { $0 + $1.value }
                }
                return daySamples.reduce(0) { $0 + $1.value } / Double(daySamples.count)
            }
            guard !dailyValues.isEmpty else { return nil }
            let average = dailyValues.reduce(0, +) / Double(dailyValues.count)
            let sampleCount = dayGroups.values.reduce(0) { $0 + $1.count }
            return (slot, average, sampleCount, dailyValues.count)
        }
        let bestWindow = windows.max { $0.1 < $1.1 }

        return VStack(alignment: .leading, spacing: 10) {
            Text("Time of day") + Text(" · ") + Text(LocalizedStringKey(title))
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(InnerStyle.primaryText)
            VStack(alignment: .leading, spacing: 10) {
                if samples.isEmpty {
                    Text("Not enough timestamped Apple Health samples for this pattern yet.")
                        .font(.system(size: 12)).foregroundStyle(InnerStyle.muted)
                } else {
                    Chart {
                        ForEach(windows, id: \.0) { item in
                            BarMark(x: .value("Time", timeLabel(item.0)), y: .value(unit, item.1))
                                .foregroundStyle(tint.gradient)
                                .cornerRadius(5)
                        }
                    }
                    .frame(height: 112)
                    .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) }
                    if let bestWindow, bestWindow.3 >= 2 {
                        Text("Your typical \(title) level was highest between \(timeLabel(bestWindow.0)) and \(timeLabel(bestWindow.0 + 1)), averaged across \(bestWindow.3) days.")
                            .font(.system(size: 11, weight: .medium)).foregroundStyle(InnerStyle.primaryText)
                    } else {
                        Text("More measurements across multiple days are needed to identify a reliable pattern.")
                            .font(.system(size: 11)).foregroundStyle(InnerStyle.muted)
                    }
                    Text(isAccumulatedMetric ? "Average amount per 4-hour window · local time · actual Health samples" : "Average of daily measurements in each 4-hour window · local time")
                        .font(.system(size: 10)).foregroundStyle(InnerStyle.muted)
                }
            }
            .padding(14)
            .background(InnerStyle.cardBackground())
        }
    }

    private func timeLabel(_ slot: Int) -> String {
        let hour = (slot * 4) % 24
        return String(format: "%02d:00", hour)
    }

    private var rowDivider: some View { Rectangle().fill(InnerStyle.primaryText.opacity(0.07)).frame(height: 1).padding(.leading, 48) }

    private func healthRow(title: String, icon: String, tint: Color, value: Double?, unit: String, digits: Int = 0) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 15, weight: .medium)).foregroundStyle(tint)
                .frame(width: 34, height: 34).background(tint.opacity(0.12), in: Circle())
            Text(LocalizedStringKey(title)).font(.system(size: 13, weight: .medium)).foregroundStyle(InnerStyle.primaryText.opacity(0.9))
            Spacer()
            Text(value.map { "\($0.formatted(.number.precision(.fractionLength(digits))))\(unit.isEmpty ? "" : " \(String(localized: String.LocalizationValue(unit), locale: appLocale))")" } ?? "—")
                .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(value == nil ? InnerStyle.muted : InnerStyle.primaryText)
        }
        .padding(.vertical, 12)
    }


    private func trendSummary(_ values: [Double]) -> String? {
        guard values.count >= 2, let first = values.first, let last = values.last else { return "Not enough real measurements for a trend yet." }
        let change = last - first
        let threshold = max(abs(first) * 0.03, 0.1)
        if abs(change) < threshold { return "Your average has remained relatively stable in this period." }
        let direction = change > 0 ? "higher" : "lower"
        let percent = abs(change / max(abs(first), 0.001) * 100)
        return "Latest value is \(percent.formatted(.number.precision(.fractionLength(0))))% \(direction) than the first recorded value."
    }

    private func average(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView().tint(InnerStyle.lavender)
            Text("Gathering your data…").font(.system(size: 13)).foregroundStyle(InnerStyle.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 260)
    }

    private var emptyView: some View {
        VStack(spacing: 14) {
            Image(systemName: "chart.xyaxis.line").font(.system(size: 30, weight: .light)).foregroundStyle(InnerStyle.lavender)
            Text("Your story starts here").font(.system(size: 19, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text("Complete a check-in and connect Apple Health. Your history will grow here over time.")
                .font(.system(size: 13)).foregroundStyle(InnerStyle.muted).multilineTextAlignment(.center).lineSpacing(4)
        }
        .padding(26).frame(maxWidth: .infinity, minHeight: 240).background(InnerStyle.cardBackground())
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle").font(.system(size: 28)).foregroundStyle(InnerStyle.peach)
            Text("Couldn’t load history").font(.headline).foregroundStyle(InnerStyle.primaryText)
            Text(message).font(.caption).foregroundStyle(InnerStyle.muted).multilineTextAlignment(.center)
            Button("Try again") { Task { await viewModel.load() } }.tint(InnerStyle.lavender)
        }
        .padding(24).frame(maxWidth: .infinity).background(InnerStyle.cardBackground())
    }
}

private struct LineChart: View {
    @Environment(\.locale) private var appLocale
    let days: [HistoryDay]
    let value: (HistoryDay) -> Double?
    let color: Color
    let domain: ClosedRange<Double>

    private var points: [HistoryDay] { days.filter { value($0) != nil } }

    var body: some View {
        Chart {
            ForEach(points) { day in
                if let metric = value(day) {
                    AreaMark(x: .value("Date", day.date), yStart: .value("Min", domain.lowerBound), yEnd: .value("Value", metric))
                        .foregroundStyle(LinearGradient(colors: [color.opacity(0.22), color.opacity(0.01)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Date", day.date), y: .value("Value", metric))
                        .interpolationMethod(.catmullRom).lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round)).foregroundStyle(color)
                    PointMark(x: .value("Date", day.date), y: .value("Value", metric))
                        .symbolSize(points.count > 14 ? 9 : 22).foregroundStyle(color)
                }
            }
        }
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(InnerStyle.primaryText.opacity(0.06))
                AxisValueLabel(format: .dateTime.locale(appLocale).day().month(.abbreviated), centered: true)
                    .foregroundStyle(InnerStyle.muted)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(InnerStyle.primaryText.opacity(0.06))
                AxisValueLabel().foregroundStyle(InnerStyle.muted)
            }
        }
        .chartPlotStyle { $0.clipped() }
        .overlay {
            if points.isEmpty {
                Text("No check-ins in this period").font(.system(size: 12)).foregroundStyle(InnerStyle.muted)
            }
        }
    }
}
