//
//  WatchTopBirdProvider.swift
//  birdoWatchWidget
//
//  Timelines for the Most Heard and Recent Activity complications.
//  TopBirdLoader does the fetching.
//

import WidgetKit

struct WatchTopBirdProvider: TimelineProvider {
    /// Fixed on the watch. Refreshing once per window is 48 times a day,
    /// inside the 40 to 70 that WidgetKit typically allows.
    static let windowMinutes = 30

    func placeholder(in context: Context) -> TopBirdEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (TopBirdEntry) -> Void) {
        if context.isPreview {
            completion(.sample)
            return
        }
        Task {
            completion(await load())
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<TopBirdEntry>) -> Void) {
        Task {
            let entry = await load()
            let window = Double(Self.windowMinutes) * 60
            var entries = [entry]
            // The system can put off a refresh. Once a result is a whole
            // window overdue, mark it as old instead of passing it off as new.
            if entry.state == .ranked || entry.state == .quiet, !entry.isStale {
                var overdue = entry
                overdue.date = entry.date.addingTimeInterval(window * 2)
                overdue.isStale = true
                entries.append(overdue)
            }
            // Failures wait as long as successes: a watch away from the
            // server's network would otherwise spend the day's refreshes.
            completion(Timeline(entries: entries, policy: .after(entry.date.addingTimeInterval(window))))
        }
    }

    /// The demo shows sample birds here as it does in the watch app.
    private func load() async -> TopBirdEntry {
        if WatchSettings.stored().demoMode {
            return .sample
        }
        return await TopBirdLoader.load(windowMinutes: Self.windowMinutes)
    }
}
