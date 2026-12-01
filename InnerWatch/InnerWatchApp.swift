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
    static let violet = Color(red: 0.486, green: 0.525, blue: 1.0)
    static let lavender = Color(red: 0.647, green: 0.678, blue: 1.0)
    static let muted = Color(red: 0.57, green: 0.61, blue: 0.79)
    static let coral = Color(red: 1.0, green: 0.49, blue: 0.42)
    static let blue = Color(red: 0.43, green: 0.68, blue: 1.0)
}

private struct InnerWatchHomeView: View {
    @State private var snapshot = WatchHealthSnapshot.load()

    var body: some View {
        TabView {
            stressPage
            sleepPage
            hrvPage
            pulsePage
        }
        .tabViewStyle(.verticalPage)
        .background(InnerWatchPalette.background.ignoresSafeArea())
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
            VStack(spacing: 8) {
                Text(snapshot.stressStatus)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.75)
                ProgressRing(value: snapshot.stressProgress, tint: InnerWatchPalette.coral, lineWidth: 5, size: 76) {
                    VStack(spacing: 1) {
                        Text(snapshot.stressText)
                            .font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                        Text("%").font(.system(size: 8, weight: .medium)).foregroundStyle(InnerWatchPalette.muted)
                    }
                }
            }
        }
    }

    private var sleepPage: some View {
        metricPage(title: "SLEEP", symbol: "moon.stars.fill") {
            VStack(spacing: 9) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 27, weight: .medium))
                    .foregroundStyle(InnerWatchPalette.lavender)
                Text(snapshot.sleepText == "—" ? "—" : "\\(snapshot.sleepText) h")
                    .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
            }
        }
    }

    private var hrvPage: some View {
        metricPage(title: "HRV", symbol: "waveform.path.ecg") {
            ProgressRing(value: snapshot.hrvProgress, tint: InnerWatchPalette.lavender, lineWidth: 5, size: 86) {
                VStack(spacing: 1) {
                    Text(snapshot.hrvText)
                        .font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                    Text("ms")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(InnerWatchPalette.muted)
                }
            }
        }
    }

    private var pulsePage: some View {
        metricPage(title: "HEART RATE", symbol: "heart.fill") {
            ProgressRing(value: snapshot.heartProgress, tint: InnerWatchPalette.coral, lineWidth: 5, size: 86) {
                VStack(spacing: 1) {
                    Text(snapshot.heartRateText)
                        .font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                    Text("bpm")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(InnerWatchPalette.muted)
                }
            }
        }
    }

    private func metricPage<Content: View>(title: String, symbol: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 18) {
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
    let tint: Color
    let lineWidth: CGFloat
    let size: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.09), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(1, max(0, value)))
                .stroke(AngularGradient(colors: [tint.opacity(0.55), tint], center: .center), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            content
                .padding(5)
        }
        .frame(width: size, height: size)
    }
}

