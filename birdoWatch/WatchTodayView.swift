//
//  WatchTodayView.swift
//  birdoWatch
//
//  Every species heard today, most detections first.
//

import SwiftUI

struct WatchTodayView: View {
    @Environment(DailySummaryModel.self) private var model
    @AppStorage(AppGroup.serverURLKey, store: AppGroup.defaults) private var serverBaseURL = ""
    @AppStorage(AppGroup.demoModeKey, store: AppGroup.defaults) private var demoMode = false

    var body: some View {
        NavigationStack {
            Group {
                if serverBaseURL.isEmpty && !demoMode {
                    setup
                } else {
                    today
                        .task(id: "\(serverBaseURL)|\(demoMode)") {
                            await model.run()
                        }
                }
            }
            .navigationTitle("Today")
        }
    }

    private var setup: some View {
        ContentUnavailableView {
            Label("Set Up on iPhone", systemImage: "iphone")
        } description: {
            Text("Open birdo on your iPhone and connect to your BirdNET-Go server.")
        } actions: {
            Button("Try Again") {
                WatchPhoneSync.shared.requestIfNeeded()
            }
        }
    }

    @ViewBuilder
    private var today: some View {
        if !model.species.isEmpty {
            List {
                if model.lastError != nil {
                    staleRow
                }
                ForEach(model.species) { row in
                    WatchSpeciesRow(row: row, lastHeard: model.lastHeard(for: row))
                }
            }
            .refreshable { await model.refresh() }
        } else if !model.hasLoaded {
            ProgressView()
        } else if model.lastError != nil {
            ContentUnavailableView {
                Label("Unreachable", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Couldn't reach \(host)")
            } actions: {
                Button("Try Again") {
                    Task { await model.refresh() }
                }
            }
        } else {
            ContentUnavailableView("Quiet So Far", systemImage: "waveform",
                                   description: Text("Nothing heard yet today"))
        }
    }

    private var host: String {
        model.baseURL?.host() ?? "server"
    }

    /// Shown above a list that could not be refreshed.
    private var staleRow: some View {
        Label {
            if let asOf = model.lastUpdated {
                Text("Offline · as of \(asOf.formatted(date: .omitted, time: .shortened))")
            } else {
                Text("Offline")
            }
        } icon: {
            Image(systemName: "exclamationmark.triangle")
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .listRowBackground(Color.clear)
    }
}

private struct WatchSpeciesRow: View {
    let row: DailySpeciesSummary
    let lastHeard: Date?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(row.commonName)
                    .font(.headline)
                    .lineLimit(2)
                if let lastHeard {
                    Text(lastHeard, format: .dateTime.hour().minute())
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Last heard \(lastHeard.formatted(date: .omitted, time: .shortened))")
                }
            }
            Spacer(minLength: 6)
            Text(row.count, format: .number)
                .font(.body.monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityLabel("\(row.count) detections today")
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WatchTodayView()
        .environment(DailySummaryModel())
}
