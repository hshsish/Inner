import SwiftUI

struct DailyFocusCard: View {
    let sleep: SleepSnapshot?

    private var title: String {
        guard let sleep else { return "Build your personal picture" }
        if sleep.duration < 6.5 * 60 * 60 { return "Give yourself a gentler pace" }
        if sleep.duration >= 8 * 60 * 60 { return "Protect what worked" }
        return "Keep your rhythm steady"
    }

    private var message: String {
        guard let sleep else {
            return "Connect Apple Health and complete a check-in to unlock more relevant daily guidance."
        }
        if sleep.duration < 6.5 * 60 * 60 {
            return "Your recorded sleep was shorter than 6.5 hours. If possible, leave room for breaks and a calmer evening."
        }
        if sleep.duration >= 8 * 60 * 60 {
            return "You recorded at least 8 hours of sleep. Notice which evening habits helped you keep this routine."
        }
        return "Your sleep duration was between 6.5 and 8 hours. A consistent bedtime can make your daily rhythm easier to maintain."
    }

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            Image(systemName: "sparkles")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(InnerStyle.lavender)
                .frame(width: 36, height: 36)
                .background(InnerStyle.lavender.opacity(0.13), in: Circle())
            VStack(alignment: .leading, spacing: 6) {
                Text("DAILY FOCUS")
                    .font(.system(size: 9, weight: .bold)).tracking(1.8)
                    .foregroundStyle(InnerStyle.lavender)
                Text(LocalizedStringKey(title))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(InnerStyle.primaryText)
                Text(LocalizedStringKey(message))
                    .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(InnerStyle.cardBackground())
    }
}
