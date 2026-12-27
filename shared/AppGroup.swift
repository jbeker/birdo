//
//  AppGroup.swift
//  birdo
//
//  Preferences and container shared between an app and its widget, on iOS and
//  on watchOS. The group does not span devices: the watch has its own copy of
//  these values, sent from the iPhone (see WatchSettings). On macOS there is no app group; the app keeps using standard defaults.
//

import Foundation

nonisolated enum AppGroup {
    static let identifier = "group.com.picosphere.birdo"

    static let serverURLKey = "serverBaseURL"
    static let widgetWindowKey = "widgetWindowMinutes"
    /// True while the app shows sample birds instead of a server.
    static let demoModeKey = "demoMode"
    static let defaultWidgetWindow = 15

    /// Shared preferences store.
    static var defaults: UserDefaults {
        #if os(iOS) || os(watchOS)
        UserDefaults(suiteName: identifier) ?? .standard
        #else
        .standard
        #endif
    }

    /// Shared container directory, or nil when the app group is unavailable.
    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }

    /// Configured server, or nil until onboarding has saved one.
    static var serverBaseURL: URL? {
        guard let stored = defaults.string(forKey: serverURLKey), !stored.isEmpty else { return nil }
        return URL(string: stored)
    }

    /// Default trailing window for the "most heard" widget, in minutes.
    static var widgetWindowMinutes: Int {
        let stored = defaults.integer(forKey: widgetWindowKey)
        return stored > 0 ? stored : defaultWidgetWindow
    }
}
