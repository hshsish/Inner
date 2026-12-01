import SwiftUI

struct SelectionButtonStyle: ButtonStyle {
    let isSelected: Bool

    @Environment(\.colorScheme) private var colorScheme

    private var isLight: Bool {
        colorScheme == .light
    }

    private var titleColor: Color {
        if isSelected {
            return .white
        }

        return isLight
            ? Color(red: 0.29, green: 0.25, blue: 0.78)
            : Color.white.opacity(0.82)
    }

    private var backgroundGradient: LinearGradient {
        if isSelected {
            return LinearGradient(
                colors: [
                    Color(red: 0.48, green: 0.42, blue: 0.98),
                    Color(red: 0.25, green: 0.52, blue: 0.96)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        if isLight {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.98),
                    Color(red: 0.91, green: 0.93, blue: 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        return LinearGradient(
            colors: [
                Color.white.opacity(0.10),
                Color.white.opacity(0.045)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var borderColor: Color {
        if isSelected {
            return Color.white.opacity(0.32)
        }

        return isLight
            ? Color(red: 0.48, green: 0.44, blue: 0.78).opacity(0.20)
            : Color.white.opacity(0.12)
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(titleColor)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(backgroundGradient)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .shadow(
                color: isSelected
                    ? Color(red: 0.43, green: 0.40, blue: 0.98).opacity(0.24)
                    : .clear,
                radius: 10,
                x: 0,
                y: 4
            )
            .animation(
                .spring(response: 0.28, dampingFraction: 0.62),
                value: isSelected
            )
            .animation(
                .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}
