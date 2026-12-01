import SwiftUI
import Charts

struct MetricDetailView: View {
    let title: String
    let value: Double?
    let unit: String
    let baseline: BaselineSnapshot?
    let icon: String
    let tint: Color
    var metric: HealthMetric? = nil
    var healthKitService: HealthKitService? = nil

    @State private var activityProgress: ActivityProgress?
    @State private var isLoadingProgress = false

    private var isActivityMetric: Bool { metric == .steps || metric == .activeEnergy }

    private var status: String {
        guard let value, let baseline else { return "Not enough personal history yet" }
        if value < baseline.range.lower { return "Below your usual range" }
        if value > baseline.range.upper { return "Above your usual range" }
        return "Within your usual range"
    }

    private var review: String {
        if isActivityMetric, let progress = activityProgress {
            let current = metric == .steps ? progress.currentSteps : progress.currentEnergy
            let usual = metric == .steps ? progress.usualStepsAtThisTime : progress.usualEnergyAtThisTime
            guard let current, let usual else {
                return "INNER needs more time-stamped Health data to compare your activity at this time of day."
            }
            let difference = abs(usual - current)
            let formattedDifference = metric == .steps ? AppFormatter.integer(Int(difference.rounded())) : AppFormatter.decimal(difference)
            let formattedUsual = metric == .steps ? AppFormatter.integer(Int(usual.rounded())) : AppFormatter.decimal(usual)
            let direction = usual >= current ? "more" : "less"
            let comparison = metric == .steps ? "steps" : "kcal"
            return "Usually by this time, you have recorded about \(formattedUsual) \(comparison). That is \(formattedDifference) \(comparison) \(direction) than today. Based on \(progress.comparisonDays) recent days."
        }
        guard let value, let baseline, baseline.median != 0 else {
            return "Keep using INNER while it builds your personal baseline. Comparisons become more useful as more days are recorded."
        }
        let delta = ((value - baseline.median) / abs(baseline.median)) * 100
        let direction = delta >= 0 ? "higher" : "lower"
        return "Your current reading is \(Int(abs(delta).rounded()))% \(direction) than your personal average of \(format(baseline.median)) \(unit). This comparison uses your recorded baseline, not a population average."
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: icon).font(.system(size: 24)).foregroundStyle(tint)
                    Text(LocalizedStringKey(title)).font(.system(size: 28, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(value.map(format) ?? "—").font(.system(size: 44, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(InnerStyle.primaryText)
                        Text(LocalizedStringKey(unit)).font(.system(size: 14)).foregroundStyle(InnerStyle.muted)
                    }
                    if !isActivityMetric { Text(LocalizedStringKey(status)).font(.system(size: 13, weight: .semibold)).foregroundStyle(tint) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(20).background(InnerStyle.cardBackground())

                if isActivityMetric {
                    VStack(alignment: .leading, spacing: 10) {
                        InnerSectionTitle(title: "Your activity today", subtitle: "Compared at the same time of day")
                        if isLoadingProgress {
                            ProgressView().tint(tint).frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            Text(LocalizedStringKey(review)).font(.system(size: 14)).foregroundStyle(InnerStyle.primaryText.opacity(0.86)).lineSpacing(5)
                        }
                    }.padding(18).background(InnerStyle.cardBackground())
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        InnerSectionTitle(title: "Your usual range", subtitle: "Compared with your personal baseline")
                        if let baseline {
                            HStack {
                                rangeValue("LOWER", baseline.range.lower)
                                Spacer()
                                rangeValue("AVERAGE", baseline.median)
                                Spacer()
                                rangeValue("UPPER", baseline.range.upper)
                            }
                            Divider().overlay(InnerStyle.primaryText.opacity(0.08))
                            HStack { Text("Days used for baseline"); Spacer(); Text("\(baseline.sampleCount)").monospacedDigit() }
                                .font(.system(size: 12)).foregroundStyle(InnerStyle.muted)
                        } else {
                            Text("A personal range will appear after enough measurements have been collected.").font(.system(size: 13)).foregroundStyle(InnerStyle.muted)
                        }
                    }.padding(18).background(InnerStyle.cardBackground())
                }

                if !isActivityMetric {
                    VStack(alignment: .leading, spacing: 9) {
                        InnerSectionTitle(title: "What this means", subtitle: "A short review of today’s reading")
                        Text(LocalizedStringKey(review)).font(.system(size: 13)).foregroundStyle(InnerStyle.primaryText.opacity(0.82)).lineSpacing(4)
                    }.padding(18).background(InnerStyle.cardBackground())
                }

                Text("INNER compares your activity with your own Health data. It does not diagnose conditions or replace medical advice.")
                    .font(.system(size: 10)).foregroundStyle(InnerStyle.muted).padding(.horizontal, 3)
            }.padding(20)
        }
        .background { InnerStyle.todayBackground().ignoresSafeArea() }
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
        .task { await loadActivityProgress() }
    }

    @MainActor
    private func loadActivityProgress() async {
        guard isActivityMetric, let healthKitService else { return }
        isLoadingProgress = true
        defer { isLoadingProgress = false }
        activityProgress = try? await healthKitService.fetchActivityProgress(for: Date())
    }

    private func rangeValue(_ label: String, _ number: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
            Text(format(number)).font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
        }
    }

    private func format(_ number: Double) -> String { AppFormatter.decimal(number) }
}
