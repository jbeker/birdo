//
//  PhoneWatchSync.swift
//  birdo
//
//  Sends the server address and demo setting to the watch app.
//

import Foundation
import WatchConnectivity

/// Holds no state of its own; WatchConnectivity calls it on a background queue.
nonisolated final class PhoneWatchSync: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = PhoneWatchSync()

    /// Call at launch, including launches in the background: a message from
    /// the watch starts the app and needs the delegate in place.
    func activate() {
        guard WCSession.isSupported() else { return }  // no watch on iPad
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Leaves the current settings for the watch to pick up when it can.
    func push() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        // A failure is not final: the watch asks for settings when it has none.
        try? session.updateApplicationContext(WatchSettings.stored().message)
    }

    // MARK: - WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                 error: (any Error)?) {
        push()
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    /// The user switched to another watch.
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    /// Among other changes, the watch app was just installed.
    func sessionWatchStateDidChange(_ session: WCSession) {
        push()
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                 replyHandler: @escaping ([String: Any]) -> Void) {
        replyHandler(WatchSettings.stored().message)
    }
}
