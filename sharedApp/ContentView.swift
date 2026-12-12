//
//  ContentView.swift
//  birdo
//
//  Tabs for the live "Now Hearing" list and the "Today" summary. Shared by
//  macOS and iOS. On iOS at regular width the two sit side by side instead.
//

import SwiftUI

struct ContentView: View {
    @Environment(NowHearingModel.self) private var model
    @AppStorage(AppGroup.serverURLKey, store: AppGroup.defaults) private var serverBaseURL = ""
    @AppStorage(AppGroup.demoModeKey, store: AppGroup.defaults) private var demoMode = false
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var showingSettings = false
    @State private var selectedTab = ScreenshotMode.initialTab
    #endif

    var body: some View {
        if serverBaseURL.isEmpty && !demoMode && !ScreenshotMode.isScreenshotRun {
            OnboardingView()
        } else {
            content
                // The stream belongs to the outer container, not the Now
                // Hearing view: a task on the tab's content would be cancelled
                // every time the Today tab is selected or the layout switches
                // between tabs and columns.
                .task(id: "\(serverBaseURL)|\(demoMode)") {
                    await model.run()
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        #if os(iOS)
        Group {
            // Regular width (an unfolded iPhone Duo, iPad, large iPhones in
            // landscape) has room for both views side by side.
            if horizontalSizeClass == .regular {
                columns
            } else {
                tabs
            }
        }
        .sheet(isPresented: $showingSettings) {
            IOSSettingsView()
        }
        #else
        TabView {
            Tab("Now Hearing", systemImage: "waveform") {
                NowHearingView()
            }
            Tab("Today", systemImage: "chart.bar") {
                TodayView()
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            statusBar
        }
        #endif
    }

    private var statusBar: some View {
        HStack {
            Spacer()
            StatusIndicator(status: model.status)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    #if os(iOS)
    private var tabs: some View {
        TabView(selection: $selectedTab) {
            Tab("Now Hearing", systemImage: "waveform", value: AppTab.nowHearing) {
                NavigationStack {
                    NowHearingView()
                        .navigationTitle("Now Hearing")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { settingsToolbar }
                }
            }
            Tab("Today", systemImage: "chart.bar", value: AppTab.today) {
                NavigationStack {
                    TodayView()
                        .navigationTitle("Today")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { settingsToolbar }
                }
            }
        }
        .tabViewBottomAccessory {
            StatusIndicator(status: model.status)
                .padding(.horizontal, 12)
        }
    }

    /// Live list on the left, today's summary on the right.
    private var columns: some View {
        HStack(spacing: 0) {
            NavigationStack {
                NowHearingView()
                    .navigationTitle("Now Hearing")
                    .navigationBarTitleDisplayMode(.inline)
            }
            Divider()
                .ignoresSafeArea()
            NavigationStack {
                TodayView()
                    .navigationTitle("Today")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { settingsToolbar }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            statusBar
        }
    }

    private var settingsToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Settings", systemImage: "gearshape") {
                showingSettings = true
            }
        }
    }
    #endif
}

/// The iOS tabs, for selecting one programmatically.
enum AppTab: Hashable {
    case nowHearing, today
}

/// Live list of birds currently being heard.
struct NowHearingView: View {
    @Environment(NowHearingModel.self) private var model

    var body: some View {
        Group {
            if model.birds.isEmpty {
                EmptyStateView(status: model.status, host: model.baseURL?.host() ?? "server")
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(model.birds) { bird in
                            BirdCardView(bird: bird)
                                .transition(.scale(scale: 0.95).combined(with: .opacity))
                        }
                    }
                    .padding(10)
                }
            }
        }
        .animation(.snappy, value: model.birds)
    }
}

private struct StatusIndicator: View {
    let status: NowHearingModel.ConnectionStatus

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
            Text(statusLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var statusColor: Color {
        switch status {
        case .connecting: .orange
        case .live: .green
        case .reconnecting: .red
        }
    }

    private var statusLabel: String {
        switch status {
        case .connecting: String(localized: "Connecting…")
        case .live: String(localized: "Live")
        case .reconnecting: String(localized: "Reconnecting…")
        }
    }
}

private struct EmptyStateView: View {
    let status: NowHearingModel.ConnectionStatus
    let host: String

    var body: some View {
        VStack(spacing: 12) {
            if status == .reconnecting {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 36))
                    .foregroundStyle(.tertiary)
                Text("Reconnecting…")
                    .font(.title3.weight(.medium))
                Text("Trying to reach \(host)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "waveform")
                    .font(.system(size: 36))
                    .foregroundStyle(.tertiary)
                Text("Listening…")
                    .font(.title3.weight(.medium))
                Text("No birds detected right now")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView()
        .environment(NowHearingModel())
        .environment(DailySummaryModel())
        .frame(width: 360, height: 480)
}
