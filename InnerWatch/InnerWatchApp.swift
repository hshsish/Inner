import SwiftUI
import WatchConnectivity
import WidgetKit

@main
struct InnerWatchApp: App {
    init() {
        WatchSessionReceiver.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            InnerWatchHomeView()
        }
    }
}

@MainActor
final class WatchSessionReceiver: NSObject, @preconcurrency WCSessionDelegate {
    static let shared = WatchSessionReceiver()
    private override init() { super.init() }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        requestLatestSnapshotIfReachable()
    }

    private func requestLatestSnapshotIfReachable() {
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return }
        session.sendMessage(["inner.request.snapshot": true], replyHandler: { response in
            guard let data = response["inner.widget.snapshot"] as? Data else { return }
            Task { @MainActor [weak self] in self?.store(data) }
        }, errorHandler: nil)
    }

    private func store(_ data: Data) {
        guard (try? JSONDecoder().decode(WatchHealthSnapshot.self, from: data)) != nil else { return }
        UserDefaults(suiteName: "group.fobos.Inner")?.set(data, forKey: "inner.widget.snapshot")
        WidgetCenter.shared.reloadAllTimelines()
        NotificationCenter.default.post(name: .innerWatchSnapshotUpdated, object: nil)
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        Task { @MainActor [weak self] in self?.store(messageData) }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let data = userInfo["inner.widget.snapshot"] as? Data else { return }
        Task { @MainActor [weak self] in self?.store(data) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext["inner.widget.snapshot"] as? Data else { return }
        Task { @MainActor [weak self] in self?.store(data) }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        Task { @MainActor [weak self] in self?.requestLatestSnapshotIfReachable() }
    }
}

extension Notification.Name {
    static let innerWatchSnapshotUpdated = Notification.Name("innerWatchSnapshotUpdated")
}

private enum InnerWatchPalette {
    static let background = Color(red: 0.027, green: 0.031, blue: 0.067)
    static let indigo = Color(red: 0.094, green: 0.110, blue: 0.243)
    static let indigoGlow = Color(red: 0.25, green: 0.23, blue: 0.78)
    static let stressIndigo = Color(red: 0.49, green: 0.53, blue: 1.0)
    static let metricGradient: [Color] = [
        Color(red: 0.39, green: 0.46, blue: 1.0),
        Color(red: 0.43, green: 0.44, blue: 1.0),
        Color(red: 0.49, green: 0.43, blue: 1.0),
        Color(red: 0.57, green: 0.44, blue: 1.0),
        Color(red: 0.65, green: 0.48, blue: 1.0),
        Color(red: 0.72, green: 0.53, blue: 0.99),
        Color(red: 0.78, green: 0.59, blue: 0.98),
        Color(red: 0.72, green: 0.53, blue: 0.99),
        Color(red: 0.65, green: 0.48, blue: 1.0),
        Color(red: 0.57, green: 0.44, blue: 1.0),
        Color(red: 0.49, green: 0.43, blue: 1.0),
        Color(red: 0.43, green: 0.44, blue: 1.0),
        Color(red: 0.39, green: 0.46, blue: 1.0)
    ]
    static let violet = Color(red: 0.486, green: 0.525, blue: 1.0)
    static let lavender = Color(red: 0.647, green: 0.678, blue: 1.0)
    static let muted = Color(red: 0.57, green: 0.61, blue: 0.79)
    static let coral = Color(red: 1.0, green: 0.49, blue: 0.42)
    static let blue = Color(red: 0.43, green: 0.68, blue: 1.0)
}

private struct InnerWatchHomeView: View {
    @State private var snapshot = WatchHealthSnapshot.load()
    @State private var selectedPage = 0

    var body: some View {
        TabView(selection: $selectedPage) {
            stressPage.tag(0)
            sleepPage.tag(1)
            hrvPage.tag(2)
            pulsePage.tag(3)
        }
        .tabViewStyle(.verticalPage)
        .onOpenURL { url in
            guard url.scheme?.lowercased() == "inner" else { return }
            let destination = url.host?.lowercased() ?? url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
            switch destination {
            case "stress": selectedPage = 0
            case "sleep": selectedPage = 1
            case "hrv": selectedPage = 2
            case "heart-rate", "vitals": selectedPage = 3
            default: break
            }
        }
        .background {
            ZStack {
                InnerWatchPalette.background
                RadialGradient(
                    colors: [
                        InnerWatchPalette.indigoGlow.opacity(0.52),
                        InnerWatchPalette.indigoGlow.opacity(0.24),
                        .clear
                    ],
                    center: .center,
                    startRadius: 2,
                    endRadius: 118
                )
                .blendMode(.screen)
            }
            .ignoresSafeArea()
        }
        .task { snapshot = WatchHealthSnapshot.load() }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            snapshot = WatchHealthSnapshot.load()
        }
        .onReceive(NotificationCenter.default.publisher(for: .innerWatchSnapshotUpdated)) { _ in
            withAnimation(.easeOut(duration: 0.25)) { snapshot = WatchHealthSnapshot.load() }
        }
    }

    private var stressPage: some View {
        metricPage(title: "STRESS", symbol: "sparkles") {
            VStack(spacing: 12) {
                ProgressRing(
                    value: snapshot.stressProgress,
                    gradient: InnerWatchPalette.metricGradient,
                    lineWidth: 9,
                    size: 94
                ) {
                    Text(snapshot.stressText)
                        .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(InnerWatchPalette.stressIndigo)
                }

                Text(snapshot.stressStatus)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(InnerWatchPalette.stressIndigo)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
    }

    private var sleepPage: some View {
        metricPage(title: "SLEEP", symbol: "moon.stars.fill") {
            VStack(spacing: 12) {
                ProgressRing(
                    value: snapshot.sleepProgress,
                    gradient: InnerWatchPalette.metricGradient,
                    lineWidth: 9,
                    size: 94
                ) {
                    VStack(spacing: 1) {
                        Text(snapshot.sleepText)
                            .font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(InnerWatchPalette.stressIndigo)
                        Text("h")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(InnerWatchPalette.stressIndigo.opacity(0.82))
                    }
                }

                Text("SLEEP DURATION")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(InnerWatchPalette.stressIndigo)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
    }

    private var hrvPage: some View {
        metricPage(title: "HRV", symbol: "waveform.path.ecg") {
            VStack(spacing: 12) {
                ProgressRing(
                    value: snapshot.hrvProgress,
                    gradient: InnerWatchPalette.metricGradient,
                    lineWidth: 9,
                    size: 94
                ) {
                    VStack(spacing: 1) {
                        Text(snapshot.hrvText)
                            .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(InnerWatchPalette.stressIndigo)
                        Text("ms")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(InnerWatchPalette.stressIndigo.opacity(0.82))
                    }
                }

                Text("HEART RATE VARIABILITY")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(0.45)
                    .foregroundStyle(InnerWatchPalette.stressIndigo)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }

    private var pulsePage: some View {
        metricPage(title: "HEART RATE", symbol: "heart.fill") {
            VStack(spacing: 12) {
                ProgressRing(
                    value: snapshot.heartProgress,
                    gradient: InnerWatchPalette.metricGradient,
                    lineWidth: 9,
                    size: 94
                ) {
                    VStack(spacing: 1) {
                        Text(snapshot.heartRateText)
                            .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(InnerWatchPalette.stressIndigo)
                        Text("bpm")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(InnerWatchPalette.stressIndigo.opacity(0.82))
                    }
                }

                Text("CURRENT PULSE")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(InnerWatchPalette.stressIndigo)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
    }

    private func metricPage<Content: View>(title: String, symbol: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .semibold))
                Text(title.uppercased())
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(1.2)
            }
            .foregroundStyle(InnerWatchPalette.lavender)
            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ProgressRing<Content: View>: View {
    let value: Double
    let gradient: [Color]
    let lineWidth: CGFloat
    let size: CGFloat
    @ViewBuilder let content: Content

    init(
        value: Double,
        tint: Color,
        lineWidth: CGFloat,
        size: CGFloat,
        @ViewBuilder content: () -> Content
    ) {
        self.value = value
        self.gradient = [tint.opacity(0.55), tint]
        self.lineWidth = lineWidth
        self.size = size
        self.content = content()
    }

    init(
        value: Double,
        gradient: [Color],
        lineWidth: CGFloat,
        size: CGFloat,
        @ViewBuilder content: () -> Content
    ) {
        self.value = value
        self.gradient = gradient
        self.lineWidth = lineWidth
        self.size = size
        self.content = content()
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.09), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(1, max(0, value)))
                .stroke(
                    AngularGradient(colors: gradient, center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            content
                .padding(5)
        }
        .frame(width: size, height: size)
        .shadow(color: gradient.first?.opacity(0.16) ?? .clear, radius: 8, y: 0)
    }
}

