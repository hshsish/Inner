import SwiftUI
import WidgetKit

private struct WidgetSnapshot: Decodable {
    let hrv: Double?
    let stress: Int?
    let updatedAt: Date
}

private struct InnerEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

private struct InnerProvider: TimelineProvider {
    func placeholder(in context: Context) -> InnerEntry {
        InnerEntry(date: .now, snapshot: WidgetSnapshot(hrv: 48, stress: 32, updatedAt: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (InnerEntry) -> Void) {
        completion(InnerEntry(date: .now, snapshot: load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<InnerEntry>) -> Void) {
        let entry = InnerEntry(date: .now, snapshot: load())
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(60 * 60))))
    }

    private func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: "group.fobos.Inner")?.data(forKey: "inner.widget.snapshot") else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}

private struct InnerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: InnerEntry

    private var hrvText: String { entry.snapshot?.hrv.map { "\(Int($0.rounded()))" } ?? "—" }
    private var stressText: String { entry.snapshot?.stress.map(String.init) ?? "—" }
    private let blue = Color(red: 0.55, green: 0.78, blue: 1)
    private let violet = Color(red: 0.77, green: 0.66, blue: 1)

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                lockScreenRectangular
            case .accessoryInline:
                Text("HRV \(hrvText) ms  ·  Stress \(stressText)%")
            case .accessoryCircular:
                lockScreenCircular
            default:
                homeScreen
            }
        }
        .containerBackground(for: .widget) {
            if family == .systemSmall || family == .systemMedium {
                ZStack {
                    LinearGradient(colors: [Color(red: 0.13, green: 0.11, blue: 0.34), Color(red: 0.055, green: 0.06, blue: 0.16)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [Color(red: 0.48, green: 0.38, blue: 0.9).opacity(0.34), .clear], center: .topTrailing, startRadius: 2, endRadius: 170)
                }
            } else {
                Color.clear
            }
        }
        .widgetURL(URL(string: "inner://today"))
    }

    private var homeScreen: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 10 : 12) {
            HStack {
                Text("INNER").font(.system(size: 11, weight: .bold, design: .rounded)).tracking(2.2)
                Spacer(minLength: 2)
                Image(systemName: "waveform.path.ecg").foregroundStyle(violet)
            }
            HStack(spacing: family == .systemSmall ? 8 : 18) {
                metric(title: "HRV", value: hrvText, unit: "ms", tint: blue, compact: family == .systemSmall)
                metric(title: "STRESS", value: stressText, unit: "%", tint: violet, compact: family == .systemSmall)
            }
            if family == .systemMedium {
                Spacer(minLength: 0)
                Text(entry.snapshot == nil ? "Open INNER to update your data" : "Updated \(entry.snapshot!.updatedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.58)).lineLimit(1)
            }
        }
        .padding(family == .systemSmall ? 12 : 16)
    }

    private func metric(title: String, value: String, unit: String, tint: Color, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 5 : 4) {
            Text(title)
                .font(.system(size: compact ? 9 : 10, weight: .semibold))
                .tracking(compact ? 0.7 : 1.2)
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: compact ? 23 : 29, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .layoutPriority(1)
                Text(unit)
                    .font(.system(size: compact ? 9 : 11, weight: .medium))
                    .foregroundStyle(tint)
                    .fixedSize()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var lockScreenRectangular: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("INNER · BODY SIGNALS").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
            HStack(spacing: 14) {
                Label { Text("\(hrvText) ms").font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit()) } icon: {
                    Image(systemName: "waveform.path.ecg").foregroundStyle(blue)
                }
                Label { Text("\(stressText)%").font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit()) } icon: {
                    Image(systemName: "brain.head.profile").foregroundStyle(violet)
                }
            }
            Text(entry.snapshot?.updatedAt.formatted(date: .omitted, time: .shortened) ?? "Open INNER to sync")
                .font(.system(size: 9, weight: .medium)).foregroundStyle(.secondary)
        }
    }

    private var lockScreenCircular: some View {
        Gauge(value: Double(entry.snapshot?.stress ?? 0), in: 0...100) {
            Text("STRESS").font(.system(size: 7, weight: .bold))
        } currentValueLabel: {
            Text(stressText == "—" ? "—" : "\(stressText)%")
                .font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit())
        }
        .gaugeStyle(.accessoryCircular)
        .tint(violet)
    }
}

struct InnerWidget: Widget {
    let kind = "InnerHealthWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InnerProvider()) { entry in
            InnerWidgetView(entry: entry)
        }
        .configurationDisplayName("INNER · HRV & Stress")
        .description("Your latest HRV and personal stress signals.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}


private struct InnerHRVCircularView: View {
    let entry: InnerEntry
    private let blue = Color(red: 0.55, green: 0.78, blue: 1)

    private var hrv: Double { entry.snapshot?.hrv ?? 0 }
    private var hrvText: String { entry.snapshot?.hrv.map { "\(Int($0.rounded()))" } ?? "—" }

    var body: some View {
        Gauge(value: min(200, max(0, hrv)), in: 0...200) {
            Text("HRV").font(.system(size: 8, weight: .bold))
        } currentValueLabel: {
            Text(hrvText == "—" ? "—" : hrvText)
                .font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit())
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .gaugeStyle(.accessoryCircular)
        .tint(blue)
        // Accessory widgets must provide their own container background.
        // The Stress circular widget gets this from InnerWidgetView; the
        // standalone HRV widget needs the same WidgetKit contract here.
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(URL(string: "inner://today"))
    }
}

struct InnerHRVLockWidget: Widget {
    let kind = "InnerHRVLockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InnerProvider()) { entry in
            InnerHRVCircularView(entry: entry)
        }
        .configurationDisplayName("INNER · HRV")
        .description("Your latest heart rate variability.")
        .supportedFamilies([.accessoryCircular])
    }
}

@main
struct InnerWidgets: WidgetBundle {
    var body: some Widget {
        InnerWidget()
        InnerHRVLockWidget()
    }
}
