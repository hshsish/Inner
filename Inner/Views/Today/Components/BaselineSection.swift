import SwiftUI

struct BaselineSection: View {
    @Environment(\.locale) private var appLocale

    let baselines: [HealthMetric: BaselineSnapshot]
    let container: AppContainer

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            InnerSectionTitle(title: "Your baseline", subtitle: "Your personal range over time")

            VStack(spacing: 0) {
                baselineRow(.hrv, icon: "waveform.path.ecg", tint: InnerStyle.blue)
                divider
                baselineRow(.restingHeartRate, icon: "heart", tint: InnerStyle.peach)
                divider
                baselineRow(.sleep, icon: "moon", tint: InnerStyle.lavender)
            }
            .padding(.horizontal, 16)
            .background(InnerStyle.cardBackground())
        }
    }

    private var divider: some View {
        Divider().overlay(InnerStyle.primaryText.opacity(0.06)).padding(.leading, 48)
    }

    private func baselineRow(_ metric: HealthMetric, icon: String, tint: Color) -> some View {
        let metadata = MetricMetadataProvider.metadata(for: metric)

        return NavigationLink {
            BaselineDetailView(metric: metric, container: container)
        } label: {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            Text(LocalizedStringKey(metadata.title))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(InnerStyle.primaryText.opacity(0.88))

            Spacer()

            if let baseline = baselines[metric] {
                Text("\(AppFormatter.decimal(baseline.range.lower))–\(AppFormatter.decimal(baseline.range.upper)) \(String(localized: String.LocalizationValue(metadata.unit), locale: appLocale))")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(InnerStyle.muted)
            } else {
                Text("Learning")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(InnerStyle.lavender)
            }
        }
        .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
    }
}
