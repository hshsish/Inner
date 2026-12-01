import SwiftUI

struct WelcomeView: View {
    let onGetStarted: () -> Void
    @State private var page = 0

    private let pages: [WelcomePage] = [
        WelcomePage(icon: "sparkles", eyebrow: "YOUR WELLBEING, IN CONTEXT", title: "Get to know your own rhythm", subtitle: "INNER brings your feelings and health signals together — so your day becomes more than a collection of numbers.", tint: InnerStyle.lavender),
        WelcomePage(icon: "moon.stars.fill", eyebrow: "SEE THE CONNECTIONS", title: "Understand what shapes your energy", subtitle: "Explore how sleep, HRV, activity and resting heart rate relate to your mood, energy and stress.", tint: InnerStyle.blue),
        WelcomePage(icon: "leaf.fill", eyebrow: "NOTICE WHAT HELPS", title: "Discover the little things that matter", subtitle: "Record work, movement, caffeine, time outdoors, rest and other daily factors. Over time, see what tends to accompany better days.", tint: InnerStyle.mint),
        WelcomePage(icon: "chart.xyaxis.line", eyebrow: "YOUR STORY, OVER TIME", title: "Make sense of your progress", subtitle: "Follow your trends, revisit the last 7, 30 or 90 days and receive a weekly reflection built from your own check-ins and Apple Health data.", tint: InnerStyle.peach)
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("INNER").font(.system(size: 13, weight: .bold, design: .rounded)).tracking(3).foregroundStyle(InnerStyle.lavender)
                Spacer()
                Button("Skip") { onGetStarted() }.font(.system(size: 13, weight: .medium)).foregroundStyle(InnerStyle.muted)
            }
            .padding(.horizontal, 26).padding(.top, 20)

            Spacer(minLength: 12)
            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                    VStack(spacing: 26) {
                        ZStack {
                            Circle().fill(item.tint.opacity(0.12)).frame(width: 206, height: 206).blur(radius: 1)
                            Circle().stroke(item.tint.opacity(0.22), lineWidth: 1).frame(width: 174, height: 174)
                            Circle().stroke(item.tint.opacity(0.10), lineWidth: 1).frame(width: 142, height: 142)
                            Image(systemName: item.icon).font(.system(size: 58, weight: .light)).foregroundStyle(LinearGradient(colors: [item.tint, InnerStyle.blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                        }
                        VStack(spacing: 12) {
                            Text(LocalizedStringKey(item.eyebrow)).font(.system(size: 10, weight: .bold, design: .rounded)).tracking(2).foregroundStyle(item.tint)
                            Text(LocalizedStringKey(item.title)).font(.system(size: 29, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                            Text(LocalizedStringKey(item.subtitle)).font(.system(size: 15)).foregroundStyle(InnerStyle.muted).multilineTextAlignment(.center).lineSpacing(5).frame(maxWidth: 320)
                        }
                    }
                    .padding(.horizontal, 28).tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 470)
            Spacer(minLength: 8)
            Button {
                if page < pages.count - 1 { withAnimation(.easeInOut) { page += 1 } } else { onGetStarted() }
            } label: {
                HStack {
                    Text(LocalizedStringKey(page == pages.count - 1 ? "Start discovering" : "Continue"))
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 20).frame(height: 58)
                .background(LinearGradient(colors: [InnerStyle.lavender, InnerStyle.blue], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            }
            .buttonStyle(.plain).padding(.horizontal, 24).padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(InnerStyle.background.ignoresSafeArea())
    }
}

private struct WelcomePage {
    let icon: String
    let eyebrow: String
    let title: String
    let subtitle: String
    let tint: Color
}
