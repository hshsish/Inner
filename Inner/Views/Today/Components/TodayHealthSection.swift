import SwiftUI

struct TodayHealthSection: View {
    @Environment(\.locale) private var appLocale
    let health: HealthSnapshot?
    let baselines: [HealthMetric: BaselineSnapshot]
    var healthKitService: HealthKitService? = nil
    var sleepPreloadStore: SleepPreloadStore? = nil

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Keep the stress aura free-floating: no glass card or frame around it.
            StressOverviewCard(health: health, baselines: baselines)
                .frame(maxWidth: .infinity)

            if let sleep = health?.sleep {
                NavigationLink {
                    SleepDetailView(sleep: sleep, healthKitService: healthKitService, preloadStore: sleepPreloadStore)
                } label: {
                    sleepCard(sleep)
                }
                .buttonStyle(.plain)
            } else {
                emptySleepCard
            }

            LazyVGrid(columns: columns, spacing: 12) {
                metricCard(title: "Heart rate", value: metricNumber(health?.heartRate), unit: "bpm", icon: "heart", tint: InnerStyle.peach, metric: .heartRate, numericValue: health?.heartRate)
                metricCard(title: "HRV", value: metricNumber(health?.hrv), unit: "ms", icon: "waveform.path.ecg", tint: InnerStyle.blue, metric: .hrv, numericValue: health?.hrv)
                metricCard(title: "Resting heart rate", value: metricNumber(health?.restingHeartRate), unit: "bpm", icon: "heart.fill", tint: InnerStyle.lavender, metric: .restingHeartRate, numericValue: health?.restingHeartRate)
                metricCard(title: "Respiratory rate", value: metricNumber(health?.respiratoryRate), unit: NSLocalizedString("breaths/min", comment: "Respiratory rate unit"), icon: "lungs", tint: InnerStyle.blue, metric: .respiratoryRate, numericValue: health?.respiratoryRate)
                metricCard(title: "Steps", value: stepsValue, unit: nil, icon: "figure.walk", tint: InnerStyle.mint, metric: .steps, numericValue: health?.steps.map(Double.init))
                metricCard(title: "Active energy", value: metricNumber(health?.activeEnergy), unit: "kcal", icon: "flame.fill", tint: InnerStyle.peach, metric: .activeEnergy, numericValue: health?.activeEnergy)
            }
        }
    }

    private func sleepCard(_ sleep: SleepSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 12) {
                iconTile("moon.fill", tint: InnerStyle.lavender, size: 58)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text("Sleep").font(.system(size: 21, weight: .bold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                        if let score = sleep.score {
                            Text("Score \(score)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(InnerStyle.lavender)
                                .padding(.horizontal, 9).padding(.vertical, 5)
                                .background(InnerStyle.lavender.opacity(0.14), in: Capsule())
                        }
                    }
                    Text("Sleep duration and continuity")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(InnerStyle.muted)
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                Text(AppFormatter.duration(sleep.duration))
                    .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(InnerStyle.primaryText)
                    .lineLimit(1).minimumScaleFactor(0.75)
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(InnerStyle.muted)
            }

            sleepStageBar(sleep)

            HStack {
                if let start = sleep.startDate, let end = sleep.endDate {
                    Text("\(start.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale))) – \(end.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(appLocale)))")
                } else {
                    Text("Sleep stages")
                }
                Spacer()
                Text("View details").foregroundStyle(InnerStyle.lavender)
            }
            .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
            .foregroundStyle(InnerStyle.muted)
        }
        .padding(18)
        .background(metricGlassBackground(cornerRadius: 28, tint: InnerStyle.lavender))
        .overlay(alignment: .topTrailing) {
            Circle().fill(InnerStyle.lavender.opacity(0.13)).frame(width: 130, height: 130).blur(radius: 42).offset(x: 28, y: -48).allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var emptySleepCard: some View {
        HStack(spacing: 14) {
            iconTile("moon.fill", tint: InnerStyle.lavender, size: 54)
            VStack(alignment: .leading, spacing: 4) {
                Text("Sleep").font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                Text("No sleep data available").font(.system(size: 13, weight: .medium)).foregroundStyle(InnerStyle.muted)
            }
            Spacer()
        }
        .padding(18)
        .background(metricGlassBackground(cornerRadius: 26, tint: InnerStyle.lavender))
    }

    private func sleepStageBar(_ sleep: SleepSnapshot) -> some View {
        GeometryReader { proxy in
            let total = max(sleep.timeInBed, 1)
            let values = [sleep.deepDuration, sleep.coreDuration, sleep.remDuration, sleep.awakeDuration]
            let colors = [Color(red: 0.42, green: 0.36, blue: 0.95), Color(red: 0.48, green: 0.56, blue: 0.98), Color(red: 0.67, green: 0.72, blue: 1.0), InnerStyle.muted.opacity(0.7)]
            HStack(spacing: 4) {
                ForEach(values.indices, id: \.self) { index in
                    if values[index] > 0 {
                        Capsule().fill(colors[index]).frame(width: max(5, (proxy.size.width - 12) * values[index] / total))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .frame(height: 9)
        .accessibilityLabel("Sleep stage duration overview")
    }

    private func metricCard(title: String, value: String, unit: String?, icon: String, tint: Color, metric: HealthMetric, numericValue: Double?) -> some View {
        NavigationLink {
            MetricDetailView(title: title, value: numericValue, unit: unit ?? "", baseline: baselines[metric], icon: icon, tint: tint, metric: metric, healthKitService: healthKitService)
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    iconTile(icon, tint: tint, size: 48)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(InnerStyle.muted.opacity(0.9))
                }
                VStack(alignment: .leading, spacing: 7) {
                    Text(LocalizedStringKey(title))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(InnerStyle.muted)
                        .lineLimit(2).minimumScaleFactor(0.85)
                        .frame(height: 34, alignment: .bottomLeading)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(value)
                            .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(InnerStyle.primaryText)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        if let unit {
                            Text(LocalizedStringKey(unit)).font(.system(size: 11, weight: .medium)).foregroundStyle(InnerStyle.muted).lineLimit(1).minimumScaleFactor(0.75)
                        }
                    }
                }
                Spacer(minLength: 0)
                Capsule().fill(LinearGradient(colors: [tint.opacity(0.72), tint.opacity(0.12)], startPoint: .leading, endPoint: .trailing)).frame(height: 2)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 176, alignment: .leading)
            .background(metricGlassBackground(cornerRadius: 25, tint: tint))
            .contentShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func iconTile(_ icon: String, tint: Color, size: CGFloat) -> some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.43, weight: .medium))
            .foregroundStyle(tint.opacity(0.98))
            .frame(width: size, height: size)
            .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: size * 0.34, style: .continuous))
    }

    private func metricGlassBackground(cornerRadius: CGFloat, tint: Color) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.105),
                        tint.opacity(0.075),
                        Color.white.opacity(0.025)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(tint.opacity(0.045))
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.24), tint.opacity(0.20), .white.opacity(0.07)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.08), radius: 14, x: 0, y: 7)
    }

    private func glassBackground(cornerRadius: CGFloat, tint: Color) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(LinearGradient(colors: [tint.opacity(0.10), .white.opacity(0.025), tint.opacity(0.045)], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.23), tint.opacity(0.18), .white.opacity(0.055)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.10), radius: 16, x: 0, y: 8)
    }

    private func metricNumber(_ value: Double?) -> String {
        guard let value else { return "—" }
        return AppFormatter.decimal(value)
    }

    private var stepsValue: String {
        guard let steps = health?.steps else { return "—" }
        return AppFormatter.integer(steps)
    }
}
