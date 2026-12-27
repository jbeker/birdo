//
//  BirdoWatchApp.swift
//  birdoWatch
//
//  watchOS entry point: today's list, plus settings received from the iPhone.
//

import SwiftUI
import WatchConnectivity
import WidgetKit

@main
struct BirdoWatchApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var daily = DailySummaryModel()

    init() {
        WatchPhoneSync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchTodayView()
                .environment(daily)
        }
        .onChange(of: scenePhase) { _, phase in
            // Reloads requested in the foreground do not count against the
            // complications' daily refresh budget.
            if phase == .active {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        // Woken because the iPhone sent settings: stay up until the session
        // has handed them to its delegate.
        .backgroundTask(.watchConnectivity) {
            while WCSession.default.activationState != .activated || WCSession.default.hasContentPending {
                do {
                    try await Task.sleep(for: .milliseconds(200))
                } catch {
                    return
                }
            }
        }
    }
}
