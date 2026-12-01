import Foundation
import WatchConnectivity

@MainActor
final class WatchConnectivityBridge: NSObject, @preconcurrency WCSessionDelegate {
    static let shared = WatchConnectivityBridge()
    private override init() { super.init() }

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Sends the latest iPhone snapshot using all appropriate WatchConnectivity
    /// delivery paths. Application context keeps only the newest state, while
    /// user info provides background delivery and a message updates a reachable watch.
    func sendLatestSnapshot() {
        guard WCSession.isSupported(),
              let data = UserDefaults(suiteName: InnerWidgetSnapshotStore.suiteName)?
                .data(forKey: InnerWidgetSnapshotStore.key) else { return }
        transfer(data)
    }

    private func transfer(_ data: Data) {
        let session = WCSession.default
        guard session.activationState == .activated else { return }

        do {
            try session.updateApplicationContext(["inner.widget.snapshot": data])
        } catch {
            // The queued user-info transfer below remains available as a fallback.
        }
        session.transferUserInfo(["inner.widget.snapshot": data])
        if session.isReachable {
            session.sendMessageData(data, replyHandler: nil, errorHandler: nil)
        }
    }

    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        guard activationState == .activated else { return }
        Task { @MainActor [weak self] in self?.sendLatestSnapshot() }
    }

    /// The watch explicitly asks for a fresh copy when its app activates.
    nonisolated func session(_ session: WCSession,
                             didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        guard message["inner.request.snapshot"] as? Bool == true,
              let data = UserDefaults(suiteName: InnerWidgetSnapshotStore.suiteName)?
                .data(forKey: InnerWidgetSnapshotStore.key) else {
            replyHandler([:])
            return
        }
        replyHandler(["inner.widget.snapshot": data])
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
