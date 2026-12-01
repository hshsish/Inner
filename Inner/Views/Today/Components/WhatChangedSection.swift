import SwiftUI

struct WhatChangedSection: View {
    @Environment(\.locale) private var appLocale

    let deviations: [MetricDeviation]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            InnerSectionTitle(title: "What changed", subtitle: "Noticing what’s different")

            if deviations.isEmpty {
                HStack(alignment: .top, spacing: 13) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 17))
                        .foregroundStyle(InnerStyle.lavender)
                        .frame(width: 38, height: 38)
                        .background(InnerStyle.lavender.opacity(0.13), in: Circle())

                    VStack(alignment: .leading, spacing: 5) {
                        Text("We’re still learning")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(InnerStyle.primaryText)
                        Text("Keep checking in. INNER will reveal your personal patterns as more data becomes available.")
                            .font(.system(size: 13))
                            .foregroundStyle(InnerStyle.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(17)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(InnerStyle.cardBackground())
            } else {
                VStack(spacing: 9) {
                    ForEach(deviations) { deviation in
                        deviationRow(deviation)
                    }
                }
            }
        }
    }

    private func deviationRow(_ deviation: MetricDeviation) -> some View {
        let metadata = MetricMetadataProvider.metadata(for: deviation.metric)

        return HStack(spacing: 12) {
            Circle()
                .fill(statusColor(deviation.status))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 4) {
                Text(LocalizedStringKey(metadata.title))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(InnerStyle.primaryText)
                Text("\(AppFormatter.decimal(deviation.currentValue)) \(String(localized: String.LocalizationValue(metadata.unit), locale: appLocale))")
                    .font(.system(size: 12))
                    .foregroundStyle(InnerStyle.muted)
            }

            Spacer()

            Text(LocalizedStringKey(statusText(deviation.status)))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(statusColor(deviation.status))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(statusColor(deviation.status).opacity(0.12), in: Capsule())
        }
        .padding(15)
        .background(InnerStyle.cardBackground())
    }

    private func statusColor(_ status: DeviationStatus) -> Color {
        switch status {
        case .withinRange: return InnerStyle.mint
        case .aboveUsual: return InnerStyle.peach
        case .belowUsual: return InnerStyle.blue
        case .significantlyDifferent: return InnerStyle.lavender
        }
    }

    private func statusText(_ status: DeviationStatus) -> String {
        switch status {
        case .withinRange: return "Usual"
        case .aboveUsual: return "Above usual"
        case .belowUsual: return "Below usual"
        case .significantlyDifferent: return "Different"
        }
    }
}
