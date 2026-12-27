//
//  BirdoiOSApp.swift
//  birdo
//
//  iOS entry point. Reloads the widget when the app leaves the foreground so
//  it reflects anything learned while the app was open, and keeps the watch
//  app's settings in step.
//

import SwiftUI
import WidgetKit

@main
struct BirdoiOSApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = NowHearingModel()
    @State private var daily = DailySummaryModel()
    @AppStorage(AppGroup.serverURLKey, store: AppGroup.defaults) private var serverBaseURL = ""
    @AppStorage(AppGroup.demoModeKey, store: AppGroup.defaults) private var demoMode = false

    init() {
        PhoneWatchSync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(model)
                .environment(daily)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        .onChange(of: serverBaseURL) { PhoneWatchSync.shared.push() }
        .onChange(of: demoMode) { PhoneWatchSync.shared.push() }
    }
}
