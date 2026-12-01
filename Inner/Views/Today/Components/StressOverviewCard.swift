import SwiftUI

struct StressOverviewCard: View {
    let health: HealthSnapshot?
    let baselines: [HealthMetric: BaselineSnapshot]

    private struct Signal {
        let value: Double
        let baseline: BaselineSnapshot
        let isHRV: Bool
    }

    private var signals: [Signal] {
        guard let health else { return [] }
        var values: [Signal] = []
        if let value = health.hrv, let baseline = baselines[.hrv], baseline.median > 0 {
            values.append(Signal(value: value, baseline: baseline, isHRV: true))
        }
        if let value = health.restingHeartRate, let baseline = baselines[.restingHeartRate], baseline.median > 0 {
            values.append(Signal(value: value, baseline: baseline, isHRV: false))
        }
        if let value = health.respiratoryRate, let baseline = baselines[.respiratoryRate], baseline.median > 0 {
            values.append(Signal(value: value, baseline: baseline, isHRV: false))
        }
        return values
    }

    /// A personal-baseline deviation index, not a clinical stress measurement.
    /// 50 means close to the user's usual median; higher values mean a more
    /// stress-like pattern (lower HRV / higher resting HR or respiratory rate).
    private var score: Int? {
        guard !signals.isEmpty else { return nil }
        let normalized = signals.map { signal -> Double in
            let baseline = signal.baseline
            let robustScale = baseline.mad > 0 ? 1.4826 * baseline.mad : baseline.median * (signal.isHRV ? 0.10 : 0.08)
            let signedDifference = signal.isHRV
                ? baseline.median - signal.value
                : signal.value - baseline.median
            return min(3, max(-3, signedDifference / max(robustScale, 0.001)))
        }
        let meanDeviation = normalized.reduce(0, +) / Double(normalized.count)
        return min(100, max(0, Int((50 + meanDeviation * 15).rounded())))
    }

    var body: some View {
        VStack(spacing: 8) {
            AuraCircleView(score: score ?? 0, hasData: score != nil)
                .frame(maxWidth: .infinity)
            if score == nil {
                Text("Not enough health data yet")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(InnerStyle.muted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(score.map { "Body stress \($0) percent" } ?? "Body stress, not enough data")
    }
}

struct AuraCircleView: View {
    let score: Int
    var hasData: Bool = true

    @State private var animate = false
    @State private var progress = 0.0

    private var auraGradient: RadialGradient {
        RadialGradient(
            colors: [
                Color(red: 0.35, green: 0.85, blue: 1.0).opacity(0.68),
                Color(red: 0.20, green: 0.55, blue: 1.0).opacity(0.46),
                Color(red: 0.15, green: 0.30, blue: 0.75).opacity(0.25),
                .clear
            ],
            center: animate ? .topLeading : .bottomTrailing,
            startRadius: 8,
            endRadius: 132
        )
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(auraGradient)
                .frame(width: 250, height: 250)
                .blur(radius: 54)
                .opacity(hasData ? 0.72 : 0.25)
            Circle()
                .fill(auraGradient)
                .frame(width: 196, height: 196)
                .blur(radius: 34)
                .opacity(hasData ? 0.82 : 0.3)
            Circle()
                .fill(auraGradient)
                .frame(width: 146, height: 146)
                .blur(radius: 23)
                .opacity(hasData ? 0.92 : 0.35)

            Circle()
                .stroke(InnerStyle.primaryText.opacity(0.12), lineWidth: 8)
                .frame(width: 132, height: 132)
            Circle()
                .trim(from: 0, to: hasData ? progress : 0.035)
                .stroke(
                    AngularGradient(
                        colors: [InnerStyle.blue, InnerStyle.lavender, InnerStyle.mint, InnerStyle.blue],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 132, height: 132)
                .shadow(color: InnerStyle.blue.opacity(0.45), radius: 8)

            VStack(spacing: 3) {
                Text(hasData ? "\(score)%" : "—")
                    .font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                Text("Stress")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.72))
            }
        }
        .frame(width: 260, height: 210)
        .scaleEffect(animate ? 1.025 : 0.985)
        .onAppear {
            withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) {
                animate = true
            }
            withAnimation(.easeOut(duration: 1.25).delay(0.15)) {
                progress = Double(min(100, max(0, score))) / 100
            }
        }
        .onChange(of: score) { _, newValue in
            withAnimation(.spring(response: 0.9, dampingFraction: 0.78)) {
                progress = Double(min(100, max(0, newValue))) / 100
            }
        }
    }
}
