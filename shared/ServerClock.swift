//
//  ServerClock.swift
//  birdo
//
//  The server's time zone. BirdNET-Go counts days and gives some times by its
//  own clock, and the device can be in another zone, such as on a trip.
//

import Foundation

nonisolated enum ServerClock {
    /// Calendar for reading the server's dates and clock times. Falls back to
    /// the device's when the server answers without a usable time; throws only
    /// when there is no answer.
    static func calendar(base: URL, session: URLSession = .shared) async throws -> Calendar {
        guard let url = URL(string: "/api/v2/health", relativeTo: base) else { throw URLError(.badURL) }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        let (data, _) = try await session.data(for: request)
        let health = try? JSONDecoder().decode(Health.self, from: data)
        return calendar(timestamp: health?.timestamp, device: .current)
    }

    private nonisolated struct Health: Decodable {
        var timestamp: String?  // RFC 3339, the server's local time
    }

    /// The device's zone is kept when it agrees with the server's offset: it
    /// also knows about changes to and from daylight saving time.
    static func calendar(timestamp: String?, device: Calendar) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = device.timeZone
        guard let timestamp, let moment = ISO8601DateFormatter().date(from: timestamp),
              let offset = utcOffset(of: timestamp), offset != device.timeZone.secondsFromGMT(for: moment),
              let zone = TimeZone(secondsFromGMT: offset)
        else { return calendar }
        calendar.timeZone = zone
        return calendar
    }

    /// Seconds east of UTC in the suffix of an RFC 3339 time: "Z" or "-05:00".
    static func utcOffset(of timestamp: String) -> Int? {
        if timestamp.hasSuffix("Z") { return 0 }
        let suffix = timestamp.suffix(6)
        let parts = suffix.dropFirst().split(separator: ":").compactMap { Int($0) }
        guard let sign = suffix.first, sign == "+" || sign == "-", parts.count == 2 else { return nil }
        return (sign == "-" ? -1 : 1) * (parts[0] * 3600 + parts[1] * 60)
    }
}
