import SwiftUI

struct TodayStateCard: View {
    let state: DailyState?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("YOUR STATE")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(InnerStyle.lavender)
                    Text("A moment with yourself")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(InnerStyle.primaryText)
                }
                Spacer()
                Image(systemName: "waveform.path")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(InnerStyle.lavender)
                    .frame(width: 42, height: 42)
                    .background(InnerStyle.lavender.opacity(0.13), in: Circle())
            }

            HStack(spacing: 10) {
                StateValueCard(title: "Mood", value: value(state?.mood), detail: "How you feel", color: InnerStyle.lavender, icon: "sun.max")
                StateValueCard(title: "Energy", value: value(state?.energy), detail: "Your drive", color: InnerStyle.mint, icon: "bolt")
                StateValueCard(title: "Stress", value: value(state?.stress), detail: "Your tension", color: InnerStyle.peach, icon: "wind")
            }
        }
        .padding(18)
        .background {
            InnerStyle.cardBackground()
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(InnerStyle.lavender.opacity(0.10))
                        .frame(width: 150, height: 150)
                        .blur(radius: 45)
                        .offset(x: 40, y: -70)
                }
                .clipShape(InnerStyle.cardShape)
        }
    }

    private func value(_ value: Double?) -> String {
        guard let value else { return "—" }
        return AppFormatter.decimal(value, maximumFractionDigits: 0)
    }
}

private struct StateValueCard: View {
    let title: String
    let value: String
    let detail: String
    let color: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 29, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(InnerStyle.primaryText)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(title))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(InnerStyle.primaryText)
                Text(LocalizedStringKey(detail))
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(InnerStyle.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(color.opacity(0.075))
                .overlay {
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .strokeBorder(color.opacity(0.16), lineWidth: 1)
                }
        }
    }
}
