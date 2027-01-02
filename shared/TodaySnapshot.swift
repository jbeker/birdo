//
//  TodaySnapshot.swift
//  birdo
//
//  The day so far in a few numbers, for the Today complication.
//

import Foundation

nonisolated struct TodaySnapshot: Codable, Equatable {
    /// Address of the server the result came from.
    var server: String
    var asOf: Date
    /// Midnight at the server, when the day described is over.
    var dayEnds: Date
    var speciesCount: Int
    var detectionCount: Int
    /// Detections of every species in each hour, midnight first.
    var hourly: [Int]

    /// `calendar` is the server's (see ServerClock).
    init(server: String, asOf: Date, calendar: Calendar, rows: [DailySpeciesSummary]) {
        self.server = server
        self.asOf = asOf
        dayEnds = calendar.dateInterval(of: .day, for: asOf)?.end ?? asOf
        speciesCount = rows.count
        detectionCount = rows.reduce(0) { $0 + $1.count }
        var hourly = Array(repeating: 0, count: 24)
        for row in rows {
            for (hour, count) in (row.hourlyCounts ?? []).prefix(24).enumerated() {
                hourly[hour] += count
            }
        }
        self.hourly = hourly
    }

    /// Hour with the most detections, or nil when no hourly counts arrived.
    var busiestHour: Int? {
        guard let most = hourly.max(), most > 0 else { return nil }
        return hourly.firstIndex(of: most)
    }

    // MARK: - Last good result

    private static func fileURL(in directory: URL) -> URL {
        directory.appendingPathComponent("widget-today.json")
    }

    /// The saved result, unless its day is over or it came from another server.
    static func load(now: Date, server: String, from directory: URL = WidgetSnapshot.defaultDirectory) -> TodaySnapshot? {
        guard let data = try? Data(contentsOf: fileURL(in: directory)),
              let saved = try? JSONDecoder().decode(TodaySnapshot.self, from: data),
              now < saved.dayEnds, saved.server == server
        else { return nil }
        return saved
    }

    func save(to directory: URL = WidgetSnapshot.defaultDirectory) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: Self.fileURL(in: directory), options: .atomic)
    }
}
