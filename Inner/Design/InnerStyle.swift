import SwiftUI
import UIKit

enum InnerStyle {
    static let background = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.035, green: 0.043, blue: 0.085, alpha: 1) : UIColor(red: 0.965, green: 0.972, blue: 0.99, alpha: 1) })
    static let surface = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.075, green: 0.086, blue: 0.15, alpha: 1) : UIColor.white })
    static let elevated = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.105, green: 0.115, blue: 0.19, alpha: 1) : UIColor(red: 0.985, green: 0.988, blue: 1, alpha: 1) })
    static let muted = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.57, green: 0.60, blue: 0.72, alpha: 1) : UIColor(red: 0.34, green: 0.43, blue: 0.66, alpha: 1) })
    static let primaryText = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? .white : UIColor(red: 0.20, green: 0.25, blue: 0.48, alpha: 1) })
    static let lavender = Color(red: 0.55, green: 0.45, blue: 0.95)
    static let blue = Color(red: 0.28, green: 0.52, blue: 0.94)
    static let mint = Color(red: 0.20, green: 0.68, blue: 0.58)
    static let peach = Color(red: 0.91, green: 0.48, blue: 0.34)

    static let cardShape = RoundedRectangle(cornerRadius: 26, style: .continuous)

    static func todayBackground() -> some View {
        ZStack {
            Color(uiColor: UIColor { trait in
                trait.userInterfaceStyle == .dark
                    ? UIColor(red: 0.035, green: 0.045, blue: 0.12, alpha: 1)
                    : UIColor(red: 0.955, green: 0.965, blue: 0.99, alpha: 1)
            })
            LinearGradient(
                colors: [
                    Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.12, green: 0.10, blue: 0.31, alpha: 1) : UIColor(red: 0.88, green: 0.88, blue: 1, alpha: 1) }),
                    Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.075, green: 0.085, blue: 0.22, alpha: 1) : UIColor(red: 0.94, green: 0.95, blue: 1, alpha: 1) }),
                    Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.035, green: 0.045, blue: 0.12, alpha: 1) : UIColor(red: 0.97, green: 0.975, blue: 1, alpha: 1) })
                ], startPoint: .topLeading, endPoint: .bottomTrailing
            )
            RadialGradient(colors: [lavender.opacity(0.16), .clear], center: .topLeading, startRadius: 8, endRadius: 440)
            RadialGradient(colors: [blue.opacity(0.09), .clear], center: .init(x: 0.92, y: 0.48), startRadius: 4, endRadius: 360)
        }
    }

    /// Shared glass surface that adapts to the selected appearance.
    static func cardBackground() -> some View {
        cardShape
            .fill(Color(uiColor: UIColor { trait in
                trait.userInterfaceStyle == .dark
                    ? UIColor(red: 0.105, green: 0.115, blue: 0.19, alpha: 0.78)
                    : UIColor.white.withAlphaComponent(0.78)
            }))
            .overlay {
                cardShape.strokeBorder(Color(uiColor: UIColor { trait in
                    trait.userInterfaceStyle == .dark
                        ? UIColor.white.withAlphaComponent(0.16)
                        : UIColor(red: 0.40, green: 0.43, blue: 0.58, alpha: 0.13)
                }), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 7)
    }

}

struct InnerSectionTitle: View {
    let title: String
    var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(LocalizedStringKey(title))
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(InnerStyle.primaryText)
            if let subtitle {
                Text(LocalizedStringKey(subtitle)).font(.system(size: 13)).foregroundStyle(InnerStyle.muted)
            }
        }
    }
}
