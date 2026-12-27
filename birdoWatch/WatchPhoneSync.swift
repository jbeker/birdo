//
//  WatchPhoneSync.swift
//  birdoWatch
//
//  Receives the server address and demo setting from the iPhone app and
//  stores them where the watch app and its complications read them.
//

import Foundation
import WatchConnectivity
import WidgetKit

/// Holds no state of its own; WatchConnectivity calls it on a background queue.
nonisolated final class WatchPhoneSync: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = WatchPhoneSync()

    func activate() {
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Asks the iPhone directly when nothing has arrived on its own, as after
    /// a fresh install. This starts the iPhone app if it is not running.
    func requestIfNeeded() {
        let stored = WatchSettings.stored()
        let session = WCSession.default
        guard stored.serverURL.isEmpty, !stored.demoMode,
              session.activationState == .activated, session.isReachable
        else { return }
        // On failure the setup screen stays up, and reachability changes
        // or its button try again.
        session.sendMessage(WatchSettings.request, replyHandler: { self.apply($0) }, errorHandler: { _ in })
    }

    private func apply(_ message: [String: Any]) {
        guard let settings = WatchSettings(message: message) else { return }
        // The views observe these defaults, so change them on the main thread.
        Task { @MainActor in
            guard settings != WatchSettings.stored() else { return }
            settings.store()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: - WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                 error: (any Error)?) {
        guard activationState == .activated else { return }
        if session.receivedApplicationContext.isEmpty {
            requestIfNeeded()
        } else {
            apply(session.receivedApplicationContext)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        apply(applicationContext)
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        requestIfNeeded()
    }
}
