import SwiftUI

/// Apple Health-inspired hypnogram. The four rows share one exact time scale;
/// every block is drawn from a real, normalized HealthKit stage interval.
struct SleepTimelineChart: View {
    @Environment(\.locale) private var appLocale
    let sleep: SleepSnapshot
    var compact = false

    private let stages = ["Awake", "REM", "Core", "Deep"]
    private let rowHeight: CGFloat = 32
    private let intervals: [SleepStageInterval]
    private let rangeStart: Date
    private let rangeEnd: Date
    private let rangeDuration: TimeInterval
    private let axisDates: [Date]

    init(sleep: SleepSnapshot, compact: Bool = false) {
        self.sleep = sleep
        self.compact = compact
        let valid = (sleep.stageIntervals ?? []).filter { $0.end > $0.start && ["Awake", "REM", "Core", "Deep"].contains($0.stage) }
        let start = valid.map(\.start).min() ?? sleep.startDate ?? Date()
        let end = valid.map(\.end).max() ?? sleep.endDate ?? start.addingTimeInterval(1)
        let duration = max(1, end.timeIntervalSince(start))
        self.intervals = valid
        self.rangeStart = start
        self.rangeEnd = end
        self.rangeDuration = duration
        self.axisDates = (0...4).map { start.addingTimeInterval(duration * Double($0) / 4) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Sleep stages")
                    .font(.system(size: compact ? 15 : 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(InnerStyle.primaryText)
                Spacer()
                if !intervals.isEmpty {
                    Text("\(timeLabel(rangeStart)) – \(timeLabel(rangeEnd))")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(InnerStyle.muted)
                }
            }
            if intervals.isEmpty {
                unavailableState
            } else {
                HStack(alignment: .top, spacing: 9) {
                    VStack(alignment: .trailing, spacing: 0) {
                        ForEach(stages, id: \.self) { stage in
                            Text(LocalizedStringKey(stage))
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(InnerStyle.muted)
                                .frame(height: rowHeight, alignment: .center)
                        }
                    }
                    .frame(width: 42)

                    VStack(spacing: 0) {
                        Canvas { context, size in
                            for index in stages.indices {
                                let y = CGFloat(index) * rowHeight + rowHeight / 2
                                var guide = Path()
                                guide.move(to: CGPoint(x: 0, y: y))
                                guide.addLine(to: CGPoint(x: size.width, y: y))
                                context.stroke(guide, with: .color(InnerStyle.primaryText.opacity(0.10)), lineWidth: 1)
                            }
                            for interval in intervals {
                                guard let row = stages.firstIndex(of: interval.stage) else { continue }
                                let lower = max(0, interval.start.timeIntervalSince(rangeStart) / rangeDuration)
                                let upper = min(1, interval.end.timeIntervalSince(rangeStart) / rangeDuration)
                                guard upper > lower else { continue }
                                let x = CGFloat(lower) * size.width
                                let right = CGFloat(upper) * size.width
                                let rect = CGRect(x: x, y: CGFloat(row) * rowHeight + 5,
                                                  width: max(1, right - x), height: rowHeight - 10)
                                context.fill(Path(roundedRect: rect, cornerRadius: 5), with: .color(color(for: interval.stage)))
                            }
                        }
                        .frame(height: rowHeight * CGFloat(stages.count))
                        HStack(spacing: 0) {
                            ForEach(axisDates.indices, id: \.self) { index in
                                Text(timeLabel(axisDates[index]))
                                    .font(.system(size: 9, weight: .medium, design: .rounded))
                                    .foregroundStyle(InnerStyle.muted)
                                    .frame(maxWidth: .infinity, alignment: index == 0 ? .leading : (index == 4 ? .trailing : .center))
                            }
                        }
                        .padding(.top, 7)
                    }
                }
                HStack(spacing: 12) {
                    legend("Deep", color: InnerStyle.blue)
                    legend("Core", color: InnerStyle.lavender)
                    legend("REM", color: InnerStyle.mint)
                    legend("Awake", color: InnerStyle.peach)
                }
                .padding(.top, 2)
            }
        }
    }

    private var unavailableState: some View {
        VStack(alignment: .leading, spacing: 7) {
            Label("Sleep stages are unavailable", systemImage: "chart.bar.xaxis")
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
            Text("Apple Health has not supplied time-stamped sleep stages for this session.")
                .font(.system(size: 11)).foregroundStyle(InnerStyle.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 90, alignment: .leading)
    }

    private func timeLabel(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale))
    }
    private func legend(_ stage: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(LocalizedStringKey(stage)).font(.system(size: 9, weight: .medium)).foregroundStyle(InnerStyle.muted)
        }
    }
    private func color(for stage: String) -> Color {
        switch stage {
        case "Deep": InnerStyle.blue
        case "Core": InnerStyle.lavender
        case "REM": InnerStyle.mint
        default: InnerStyle.peach
        }
    }
}

/// A time-of-night line chart for real respiratory-rate / heart-rate samples.
/// Samples are filtered to actual asleep intervals, so a long awake break is not
/// presented as sleep physiology.
struct SleepVitalTimelineChart: View {
    @Environment(\.locale) private var appLocale

    let title: String
    let subtitle: String
    let samples: [TimedHealthSample]
    let sleep: SleepSnapshot
    let metric: TimedHealthMetric
    let unit: String
    let tint: Color

    private let values: [TimedHealthSample]
    private let plottedValues: [TimedHealthSample]
    private let start: Date
    private let end: Date
    private let span: TimeInterval
    private let recordedMinimum: Double
    private let recordedMaximum: Double
    private let averageValue: Double
    private let minValue: Double
    private let maxValue: Double

    init(title: String, subtitle: String, samples: [TimedHealthSample], sleep: SleepSnapshot, metric: TimedHealthMetric, unit: String, tint: Color) {
        self.title = title
        self.subtitle = subtitle
        self.samples = samples
        self.sleep = sleep
        self.metric = metric
        self.unit = unit
        self.tint = tint

        let intervals: [SleepStageInterval] = {
            let recorded = (sleep.stageIntervals ?? []).filter { $0.stage != "Awake" && $0.end > $0.start }
            if !recorded.isEmpty { return recorded }
            guard let first = sleep.startDate, let last = sleep.endDate, last > first else { return [] }
            return [SleepStageInterval(stage: "Core", start: first, end: last)]
        }()
        let filtered = samples.filter { sample in
            guard sample.metric == metric else { return false }
            return intervals.contains { sample.date >= $0.start && sample.date <= $0.end }
        }.sorted { $0.date < $1.date }
        let firstDate = sleep.startDate ?? filtered.first?.date ?? Date()
        let lastDate = sleep.endDate ?? filtered.last?.date ?? firstDate.addingTimeInterval(1)
        let low = filtered.map(\.value).min() ?? 0
        let high = filtered.map(\.value).max() ?? 1
        let average = filtered.isEmpty ? 0 : filtered.reduce(0.0) { $0 + $1.value } / Double(filtered.count)
        let padding = max(1, (high - low) * 0.18)

        self.values = filtered
        self.plottedValues = Self.downsample(filtered, limit: 120)
        self.start = firstDate
        self.end = lastDate
        self.span = max(1, lastDate.timeIntervalSince(firstDate))
        self.recordedMinimum = low
        self.recordedMaximum = high
        self.averageValue = average
        self.minValue = low - padding
        self.maxValue = high + padding
    }

    /// Keep the chart lightweight while preserving the true min/max values in the summary.
    /// The line uses at most 120 real samples selected at even intervals.
    private static func downsample(_ samples: [TimedHealthSample], limit: Int) -> [TimedHealthSample] {
        guard samples.count > limit else { return samples }
        let step = Double(samples.count - 1) / Double(limit - 1)
        var result: [TimedHealthSample] = []
        result.reserveCapacity(limit)
        for index in 0..<limit {
            let sourceIndex = min(samples.count - 1, Int((Double(index) * step).rounded()))
            result.append(samples[sourceIndex])
        }
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            titleView
            if values.count < 2 {
                insufficientDataView
            } else {
                chartContent
            }
        }
    }

    private var titleView: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(LocalizedStringKey(title))
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(InnerStyle.primaryText)
            Text(LocalizedStringKey(subtitle))
                .font(.system(size: 10))
                .foregroundStyle(InnerStyle.muted)
        }
    }

    private var insufficientDataView: some View {
        Text("Not enough measurements during this sleep session")
            .font(.system(size: 11))
            .foregroundStyle(InnerStyle.muted)
            .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
    }

    private var chartContent: some View {
        VStack(alignment: .leading, spacing: 5) {
            valueSummary
            HStack(alignment: .center, spacing: 12) {
                chartCanvas
                    .frame(maxWidth: .infinity)
                extremaSummary
                    .frame(width: 58, alignment: .trailing)
            }
            timeAxis
        }
    }

    private var valueSummary: some View {
        HStack {
            Text("\(Int(averageValue.rounded())) \(String(localized: String.LocalizationValue(unit), locale: appLocale))")
                .font(.system(size: 23, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(tint)
            Spacer()
            Text("\(values.count) samples")
                .font(.system(size: 9))
                .foregroundStyle(InnerStyle.muted)
        }
    }


    private var extremaSummary: some View {
        VStack(alignment: .trailing, spacing: 14) {
            VStack(alignment: .trailing, spacing: 2) {
                Text("MAX")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(InnerStyle.muted)
                Text("\(Int(recordedMaximum.rounded()))")
                    .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(InnerStyle.primaryText)
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text("MIN")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(InnerStyle.muted)
                Text("\(Int(recordedMinimum.rounded()))")
                    .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(InnerStyle.primaryText)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var chartCanvas: some View {
        Canvas { context, size in
            drawGrid(in: &context, size: size)
            drawLine(in: &context, size: size)
            drawSampleDots(in: &context, size: size)
        }
        .frame(height: 92)
    }

    private var timeAxis: some View {
        HStack {
            Text(start.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale)))
            Spacer()
            Text(end.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale)))
        }
        .font(.system(size: 9, weight: .medium))
        .foregroundStyle(InnerStyle.muted)
    }

    private func drawGrid(in context: inout GraphicsContext, size: CGSize) {
        let fractions: [CGFloat] = [0.2, 0.5, 0.8]
        for fraction in fractions {
            let y = size.height * fraction
            var grid = Path()
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
            context.stroke(grid, with: .color(InnerStyle.primaryText.opacity(0.10)), lineWidth: 1)
        }
    }

    private func drawLine(in context: inout GraphicsContext, size: CGSize) {
        var line = Path()
        for (index, sample) in plottedValues.enumerated() {
            let point = chartPoint(for: sample, size: size)
            if index == 0 {
                line.move(to: point)
            } else {
                line.addLine(to: point)
            }
        }
        let style = StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)
        context.stroke(line, with: .color(tint), style: style)
    }

    private func drawSampleDots(in context: inout GraphicsContext, size: CGSize) {
        // Individual dots add little information and are expensive to render on dense HealthKit data.
        // The line remains visible and the summary retains exact sample count/extrema.
        guard plottedValues.count <= 48 else { return }
        for sample in plottedValues {
            let point = chartPoint(for: sample, size: size)
            let dotRect = CGRect(x: point.x - 2, y: point.y - 2, width: 4, height: 4)
            context.fill(Path(ellipseIn: dotRect), with: .color(tint))
        }
    }

    private func chartPoint(for sample: TimedHealthSample, size: CGSize) -> CGPoint {
        let elapsed = sample.date.timeIntervalSince(start)
        let xFraction = elapsed / span
        let x = CGFloat(xFraction) * size.width
        let valueRange = max(0.001, maxValue - minValue)
        let normalized = (sample.value - minValue) / valueRange
        let y = size.height * (1 - CGFloat(normalized))
        let boundedX = min(size.width, max(0, x))
        let boundedY = min(size.height, max(0, y))
        return CGPoint(x: boundedX, y: boundedY)
    }
}
