import SwiftUI

struct BaselineDetailView: View {
    @Environment(\.locale) private var appLocale
    let metric: HealthMetric
    let container: AppContainer
    @State private var baseline: BaselineSnapshot?
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("YOUR PERSONAL RANGE").font(.system(size: 10, weight: .bold)).tracking(2).foregroundStyle(InnerStyle.lavender)
                    Text(LocalizedStringKey(MetricMetadataProvider.metadata(for: metric).title)).font(.system(size: 28, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                    Text("Calculated from your own recent Apple Health history.").font(.system(size: 13)).foregroundStyle(InnerStyle.muted)
                }
                if isLoading { ProgressView().tint(InnerStyle.lavender).frame(maxWidth: .infinity, minHeight: 120) }
                else if let baseline {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("PERSONAL BASELINE").font(.system(size: 9, weight: .bold)).tracking(1.3).foregroundStyle(InnerStyle.muted)
                        Text("\(baseline.range.lower.formatted(.number.precision(.fractionLength(1)))) – \(baseline.range.upper.formatted(.number.precision(.fractionLength(1))))")
                            .font(.system(size: 27, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                        Text("\(baseline.sampleCount) recorded days · updated \(baseline.calculatedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(appLocale)))")
                            .font(.system(size: 11)).foregroundStyle(InnerStyle.muted)
                    }.padding(18).background(InnerStyle.cardBackground())
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Not enough history yet").font(.headline).foregroundStyle(InnerStyle.primaryText)
                        Text(errorMessage ?? "Keep Apple Health connected. INNER will calculate your personal range when enough measurements are available.")
                            .font(.system(size: 13)).foregroundStyle(InnerStyle.muted)
                    }.padding(18).background(InnerStyle.cardBackground())
                }
            }.padding(20)
        }
        .background { InnerStyle.todayBackground().ignoresSafeArea() }
        .navigationTitle("Personal baseline")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        do { baseline = try await container.baselineRepository.fetch(metric: metric) }
        catch { errorMessage = error.localizedDescription }
        isLoading = false
    }
}
