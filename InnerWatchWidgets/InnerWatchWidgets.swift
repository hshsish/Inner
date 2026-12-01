import SwiftUI

import WidgetKit



private struct InnerWatchEntry: TimelineEntry {

    let date: Date

    let snapshot: WatchHealthSnapshot

}



private struct InnerWatchProvider: TimelineProvider {

    func placeholder(in context: Context) -> InnerWatchEntry { .init(date: .now, snapshot: .load()) }

    func getSnapshot(in context: Context, completion: @escaping (InnerWatchEntry) -> Void) {

        completion(.init(date: .now, snapshot: .load()))

    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<InnerWatchEntry>) -> Void) {

        let entry = InnerWatchEntry(date: .now, snapshot: .load())

        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(60 * 30))))

    }

}



private enum InnerWidgetKind {

    case stress

    case hrv

    case sleep

    case vitals

}



private enum InnerWidgetPalette {

    static let violet = Color(red: 0.49, green: 0.53, blue: 1.0)

    static let lavender = Color(red: 0.66, green: 0.69, blue: 1.0)

    static let blue = Color(red: 0.43, green: 0.68, blue: 1.0)

    static let coral = Color(red: 1.0, green: 0.49, blue: 0.42)

    static let muted = Color(red: 0.65, green: 0.69, blue: 0.84)

    static let ringGradient: [Color] = [
        Color(red: 0.25, green: 0.66, blue: 1.0),
        Color(red: 0.34, green: 0.53, blue: 1.0),
        Color(red: 0.48, green: 0.43, blue: 1.0),
        Color(red: 0.66, green: 0.40, blue: 1.0),
        Color(red: 0.86, green: 0.43, blue: 0.94),
        Color(red: 0.98, green: 0.48, blue: 0.78),
        Color(red: 0.86, green: 0.43, blue: 0.94),
        Color(red: 0.66, green: 0.40, blue: 1.0),
        Color(red: 0.48, green: 0.43, blue: 1.0),
        Color(red: 0.34, green: 0.53, blue: 1.0),
        Color(red: 0.25, green: 0.66, blue: 1.0)
    ]

}



private extension View {
    func innerGradientGaugeRing(
        value: Double,
        range: ClosedRange<Double>
    ) -> some View {
        overlay {
            AngularGradient(
                gradient: Gradient(colors: InnerWidgetPalette.ringGradient),
                center: .center,
                startAngle: .degrees(-90),
                endAngle: .degrees(270)
            )
            .mask {
                Gauge(value: value, in: range) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .gaugeStyle(.accessoryCircular)
                .tint(.white)
            }
            .allowsHitTesting(false)
        }
    }
}

private struct InnerWatchWidgetView: View {

    @Environment(\.widgetFamily) private var family

    let entry: InnerWatchEntry

    let kind: InnerWidgetKind



    private var snapshot: WatchHealthSnapshot { entry.snapshot }

    private var languageCode: String { "en" }



    private func label(_ key: String) -> String {

        let translations: [String: [String: String]] = [

            "TODAY": ["en": "TODAY", "ru": "СЕГОДНЯ", "es": "HOY"],

            "SLEEP": ["en": "SLEEP", "ru": "СОН", "es": "SUEÑO"],

            "HEART RATE": ["en": "HEART RATE", "ru": "ПУЛЬС", "es": "PULSO"],

            "HRV": ["en": "HRV", "ru": "ВСР", "es": "VFC"],

            "STRESS": ["en": "STRESS", "ru": "СТРЕСС", "es": "ESTRÉS"]

        ]

        return translations[key]?[languageCode] ?? translations[key]?["en"] ?? key

    }



    var body: some View {

        Group {

            switch family {

            case .accessoryCircular:

                circular

            case .accessoryInline:

                inline

            default:

                rectangular

            }

        }

        .containerBackground(for: .widget) {

            ZStack {

                Color(red: 0.035, green: 0.04, blue: 0.10)

                RadialGradient(colors: [InnerWidgetPalette.violet.opacity(0.28), .clear], center: .topLeading, startRadius: 0, endRadius: 140)

                LinearGradient(colors: [InnerWidgetPalette.violet.opacity(0.12), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)

            }

        }

        .widgetURL(URL(string: "inner://today"))

    }



    @ViewBuilder

    private var circular: some View {

        switch kind {

        case .stress:

            Gauge(value: Double(snapshot.stress ?? 0), in: 0...100) {

                Text(label("STRESS")).font(.system(size: 7, weight: .bold))

            } currentValueLabel: {

                Text(snapshot.stressText == "—" ? "—" : snapshot.stressText)

                    .font(.system(size: 16, weight: .bold, design: .rounded).monospacedDigit())

            }

            .gaugeStyle(.accessoryCircular)

            .tint(InnerWidgetPalette.lavender)
            .innerGradientGaugeRing(value: Double(snapshot.stress ?? 0), range: 0...100)

        case .hrv:

            Gauge(value: min(200, max(0, snapshot.hrv ?? 0)), in: 0...200) {

                Text(label("HRV")).font(.system(size: 7, weight: .bold))

            } currentValueLabel: {

                Text(snapshot.hrvText)

                    .font(.system(size: 15, weight: .bold, design: .rounded).monospacedDigit())

                    .minimumScaleFactor(0.7)

                    .lineLimit(1)

            }

            .gaugeStyle(.accessoryCircular)

            .tint(InnerWidgetPalette.blue)
            .innerGradientGaugeRing(value: min(200, max(0, snapshot.hrv ?? 0)), range: 0...200)

        case .sleep:

            Gauge(value: snapshot.sleepProgress, in: 0...1) {

                Image(systemName: "moon.stars.fill")

            } currentValueLabel: {

                Text(snapshot.sleepText == "—" ? "—" : snapshot.sleepText)

                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())

            }

            .gaugeStyle(.accessoryCircular)

            .tint(InnerWidgetPalette.violet)
            .innerGradientGaugeRing(value: snapshot.sleepProgress, range: 0...1)

        case .vitals:

            Gauge(value: snapshot.hrvProgress, in: 0...1) {

                Text(label("HRV")).font(.system(size: 7, weight: .bold))

            } currentValueLabel: {

                Text(snapshot.hrvText).font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())

            }

            .gaugeStyle(.accessoryCircular)

            .tint(InnerWidgetPalette.blue)
            .innerGradientGaugeRing(value: snapshot.hrvProgress, range: 0...1)

        }

    }



    private var inline: some View {

        Group {

            switch kind {

            case .stress: Text("INNER · \(label("STRESS")) \(snapshot.stressText)%")

            case .hrv: Text("INNER · \(label("HRV")) \(snapshot.hrvText) ms")

            case .sleep: Text("INNER · \(label("SLEEP")) \(snapshot.sleepText)h")

            case .vitals: Text("INNER · \(label("HEART RATE")) \(snapshot.heartRateText) · \(label("HRV")) \(snapshot.hrvText)")

            }

        }

    }



    @ViewBuilder

    private var rectangular: some View {

        switch kind {

        case .stress:

            stressRectangular

        case .hrv:

            vitalsRectangular

        case .sleep:

            sleepRectangular

        case .vitals:

            vitalsRectangular

        }

    }



    private var stressRectangular: some View {

        VStack(alignment: .leading, spacing: 5) {

            HStack {

                brandLabel

                Spacer()

                Text(snapshot.stressStatus.uppercased())

                    .font(.system(size: 7, weight: .bold))

                    .foregroundStyle(InnerWidgetPalette.lavender)

                    .lineLimit(1)

            }

            HStack(alignment: .center, spacing: 9) {

                ZStack {

                    Circle().stroke(.white.opacity(0.12), lineWidth: 4)

                    Circle().trim(from: 0, to: snapshot.stressProgress)

                        .stroke(InnerWidgetPalette.lavender, style: StrokeStyle(lineWidth: 4, lineCap: .round))

                        .rotationEffect(.degrees(-90))

                    Text(snapshot.stressText == "—" ? "—" : "\(snapshot.stressText)%")

                        .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())

                        .minimumScaleFactor(0.6)

                        .lineLimit(1)

                }

                .frame(width: 43, height: 43)

                VStack(alignment: .leading, spacing: 2) {

                    Text(label("STRESS")).font(.system(size: 10, weight: .bold)).foregroundStyle(.white)

                    Text(snapshot.stressDescription).font(.system(size: 8)).foregroundStyle(InnerWidgetPalette.muted).lineLimit(2)

                    HStack(spacing: 8) {

                        compactValue(label("HRV"), snapshot.hrvText)

                        compactValue(label("HEART RATE"), snapshot.heartRateText)

                    }

                    .padding(.top, 1)

                }

                Spacer(minLength: 0)

            }

        }

        .padding(.vertical, 1)

    }



    private var sleepRectangular: some View {

        VStack(alignment: .leading, spacing: 6) {

            HStack {

                brandLabel

                Spacer()

                Image(systemName: "moon.stars.fill").foregroundStyle(InnerWidgetPalette.lavender)

            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {

                Text(snapshot.sleepText)

                    .font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit())

                    .foregroundStyle(.white)

                Text("h").font(.system(size: 10, weight: .medium)).foregroundStyle(InnerWidgetPalette.muted)

                Spacer()

                Text(label("SLEEP")).font(.system(size: 8, weight: .bold)).foregroundStyle(InnerWidgetPalette.lavender)

            }

            GeometryReader { proxy in

                ZStack(alignment: .leading) {

                    Capsule().fill(.white.opacity(0.10))

                    Capsule().fill(LinearGradient(colors: [InnerWidgetPalette.violet, InnerWidgetPalette.lavender], startPoint: .leading, endPoint: .trailing))

                        .frame(width: proxy.size.width * snapshot.sleepProgress)

                }

            }

            .frame(height: 5)

        }

        .padding(.vertical, 1)

    }



    private var vitalsRectangular: some View {

        HStack(spacing: 0) {

            vitalColumn(title: label("HEART RATE"), value: snapshot.heartRateText, unit: "bpm", tint: InnerWidgetPalette.coral, symbol: "heart.fill")

            Rectangle()

                .fill(.white.opacity(0.14))

                .frame(width: 1, height: 38)

                .padding(.horizontal, 8)

            vitalColumn(title: label("HRV"), value: snapshot.hrvText, unit: "ms", tint: InnerWidgetPalette.lavender, symbol: "waveform.path.ecg")

        }

        .padding(.horizontal, 5)

        .padding(.vertical, 5)

        .frame(maxWidth: .infinity, maxHeight: .infinity)

    }



    private var brandLabel: some View {

        HStack(spacing: 4) {

            Image(systemName: "sparkle").font(.system(size: 8, weight: .bold)).foregroundStyle(InnerWidgetPalette.lavender)

            Text("INNER").font(.system(size: 8, weight: .heavy, design: .rounded)).tracking(1.5).foregroundStyle(.white)

            Text("·").foregroundStyle(InnerWidgetPalette.violet)

            Text(label("TODAY")).font(.system(size: 7, weight: .semibold)).foregroundStyle(InnerWidgetPalette.muted)

        }

    }



    private func compactValue(_ title: String, _ value: String) -> some View {

        HStack(spacing: 2) {

            Text(title).font(.system(size: 6, weight: .medium)).foregroundStyle(InnerWidgetPalette.muted)

            Text(value).font(.system(size: 8, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(.white)

        }

    }



    private func vitalColumn(title: String, value: String, unit: String, tint: Color, symbol: String) -> some View {

        VStack(alignment: .center, spacing: 4) {

            HStack(spacing: 4) {

                Image(systemName: symbol).font(.system(size: 9, weight: .semibold)).foregroundStyle(tint)

                Text(title).font(.system(size: 8, weight: .bold)).foregroundStyle(InnerWidgetPalette.muted).lineLimit(1).minimumScaleFactor(0.75)

            }

            HStack(alignment: .firstTextBaseline, spacing: 3) {

                Text(value).font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.65)

                Text(unit).font(.system(size: 8, weight: .medium)).foregroundStyle(tint)

            }

        }

        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

    }

}



private struct InnerWidgetConfiguration: Widget {

    let kind: String

    let displayName: String

    let description: String

    let contentKind: InnerWidgetKind



    // WidgetKit creates widget configurations through a zero-argument initializer.

    // Keep it available while also allowing the bundle to provide per-widget settings.

    init() {

        self.init(

            kind: "InnerWatchStress",

            displayName: "INNER · Stress",

            description: "Stress level",

            contentKind: .stress

        )

    }



    init(kind: String, displayName: String, description: String, contentKind: InnerWidgetKind) {

        self.kind = kind

        self.displayName = displayName

        self.description = description

        self.contentKind = contentKind

    }



    var body: some WidgetConfiguration {

        StaticConfiguration(kind: kind, provider: InnerWatchProvider()) { entry in

            InnerWatchWidgetView(entry: entry, kind: contentKind)

        }

        .configurationDisplayName(displayName)

        .description(description)

        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])

        .contentMarginsDisabled()

    }

}



@main

struct InnerWatchWidgets: WidgetBundle {

    var body: some Widget {

        InnerWidgetConfiguration(

            kind: "InnerWatchStress",

            displayName: "INNER · Stress",

            description: "Stress level",

            contentKind: .stress

        )

        InnerWidgetConfiguration(

            kind: "InnerWatchHRV",

            displayName: "INNER · HRV",

            description: "Heart rate variability",

            contentKind: .hrv

        )

        InnerWidgetConfiguration(

            kind: "InnerWatchSleep",

            displayName: "INNER · Sleep",

            description: "Sleep duration",

            contentKind: .sleep

        )

        InnerWidgetConfiguration(

            kind: "InnerWatchVitals",

            displayName: "INNER · Vitals",

            description: "Heart rate and HRV",

            contentKind: .vitals

        )

    }

}
