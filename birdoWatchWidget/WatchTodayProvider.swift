//
//  WatchTodayProvider.swift
//  birdoWatchWidget
//
//  Timeline for the Today complication, from the daily species summary that
//  the watch app lists. Falls back to the last good result of the same day.
//

import WidgetKit

struct WatchTodayEntry: TimelineEntry {
    var date: Date
    /// Nil when there is nothing to show; `problem` then says why.
    var snapshot: TodaySnapshot?
    var problem: TopBirdEntry.State = .unavailable
    var isStale = false
    var host = ""

    /// "as of" text when showing old data, nil when fresh.
    var staleText: String? {
        guard isStale, let snapshot else { return nil }
        return String(localized: "as of \(HeardTime.text(snapshot.asOf, now: date))")
    }

    /// Sample data for the gallery, placeholders, and the demo. The totals
    /// match the demo list in the watch app.
    static var sample: WatchTodayEntry {
        let now = Date()
        var snapshot = TodaySnapshot(server: "", asOf: now, day: DailySummaryQuery.dateString(for: now), rows: [])
        snapshot.speciesCount = 12
        snapshot.hourly.replaceSubrange(4..<10, with: [14, 96, 248, 231, 187, 126])
        snapshot.detectionCount = snapshot.hourly.reduce(0, +)
        return WatchTodayEntry(date: now, snapshot: snapshot)
    }
}

struct WatchTodayProvider: TimelineProvider {
    private static let refreshInterval: TimeInterval = 30 * 60

    func placeholder(in context: Context) -> WatchTodayEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (WatchTodayEntry) -> Void) {
        if context.isPreview {
            completion(.sample)
            return
        }
        Task {
            completion(await load())
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<WatchTodayEntry>) -> Void) {
        Task {
            let entry = await load()
            let calendar = Calendar.current
            let midnight = calendar.date(byAdding: .day, value: 1, to: entry.date)
                .map(calendar.startOfDay(for:)) ?? .distantFuture
            var entries = [entry]
            // Mark the tally as old when a refresh is long overdue, or when
            // the day it describes has ended.
            if entry.snapshot != nil, !entry.isStale {
                var overdue = entry
                overdue.date = min(entry.date.addingTimeInterval(Self.refreshInterval * 2), midnight)
                overdue.isStale = true
                entries.append(overdue)
            }
            let next = min(entry.date.addingTimeInterval(Self.refreshInterval), midnight)
            completion(Timeline(entries: entries, policy: .after(next)))
        }
    }

    private func load() async -> WatchTodayEntry {
        if WatchSettings.stored().demoMode {
            return .sample
        }
        let now = Date()
        guard let base = AppGroup.serverBaseURL else {
            return WatchTodayEntry(date: now, problem: .unconfigured)
        }
        let day = DailySummaryQuery.dateString(for: now)
        do {
            let rows = try await DailySummaryQuery.fetch(base: base, day: day, session: TopBirdLoader.session)
            let snapshot = TodaySnapshot(server: base.absoluteString, asOf: now, day: day, rows: rows)
            snapshot.save()
            return WatchTodayEntry(date: now, snapshot: snapshot)
        } catch {
            return WatchTodayEntry(date: now, snapshot: .load(day: day, server: base.absoluteString), isStale: true,
                                   host: base.host() ?? base.absoluteString)
        }
    }
}
