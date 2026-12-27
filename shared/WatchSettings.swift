//
//  WatchSettings.swift
//  birdo
//
//  What the iPhone app tells the watch app. App groups do not span devices,
//  so these travel over WatchConnectivity as a property-list dictionary.
//

import Foundation

nonisolated struct WatchSettings: Equatable, Sendable {
    /// Server address, empty when none is set up.
    var serverURL: String
    var demoMode: Bool

    /// Message the watch sends to ask for the current settings.
    static let request = ["request": "settings"]

    init(serverURL: String, demoMode: Bool) {
        self.serverURL = serverURL
        self.demoMode = demoMode
    }

    /// Nil when the dictionary is not a settings message.
    init?(message: [String: Any]) {
        guard let serverURL = message[AppGroup.serverURLKey] as? String else { return nil }
        self.init(serverURL: serverURL, demoMode: message[AppGroup.demoModeKey] as? Bool ?? false)
    }

    var message: [String: Any] {
        [AppGroup.serverURLKey: serverURL, AppGroup.demoModeKey: demoMode]
    }

    /// Settings saved on this device.
    static func stored(in defaults: UserDefaults = AppGroup.defaults) -> WatchSettings {
        WatchSettings(serverURL: defaults.string(forKey: AppGroup.serverURLKey) ?? "",
                      demoMode: defaults.bool(forKey: AppGroup.demoModeKey))
    }

    func store(in defaults: UserDefaults = AppGroup.defaults) {
        defaults.set(serverURL, forKey: AppGroup.serverURLKey)
        defaults.set(demoMode, forKey: AppGroup.demoModeKey)
    }
}
