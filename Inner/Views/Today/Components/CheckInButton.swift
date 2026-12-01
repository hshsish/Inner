import SwiftUI

struct CheckInButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                Text("Daily check-in")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(InnerStyle.primaryText)
            .padding(.horizontal, 19)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background {
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [InnerStyle.lavender.opacity(0.95), Color(red: 0.39, green: 0.43, blue: 0.88)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: InnerStyle.lavender.opacity(0.22), radius: 18, y: 8)
            }
        }
        .buttonStyle(.plain)
    }
}
