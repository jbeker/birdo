//
//  DetectionQuery.swift
//  birdo
//
//  Builds the BirdNET-Go query for a trailing time window and ranks the
//  species heard in it. Pure functions so they can be tested without a server.
//

import Foundation

nonisolated enum DetectionQuery {
    /// Rows to ask for, newest first. The larger page is fetched only when the
    /// window holds more than the smaller one. It is the most the server
    /// allows, so a busier window loses its oldest detections.
    static let pageSizes = [200, 1000]

    nonisolated struct SpeciesCount: Codable, Identifiable, Equatable {
        var scientificName: String
        var commonName: String
        var count: Int
        var lastHeard: Date

        var id: String { scientificName }
    }

    /// Days, as YYYY-MM-DD, that contain `[now - window, now]` in every time
    /// zone. The server reads dates in its own zone, which the device may not
    /// share, so each end of the UTC range gets a day to spare.
    static func dayRange(now: Date, windowMinutes: Int) -> (start: String, end: String) {
        let day: TimeInterval = 24 * 60 * 60
        let window = Double(max(1, windowMinutes)) * 60
        return (utcDay(now.addingTimeInterval(-window - day)), utcDay(now.addingTimeInterval(day)))
    }

    private static func utcDay(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func url(now: Date, windowMinutes: Int, pageSize: Int, base: URL) -> URL? {
        guard let endpoint = URL(string: "/api/v2/detections", relativeTo: base),
              var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: true)
        else { return nil }
        let days = dayRange(now: now, windowMinutes: windowMinutes)
        components.queryItems = [
            URLQueryItem(name: "start_date", value: days.start),
            URLQueryItem(name: "end_date", value: days.end),
            URLQueryItem(name: "numResults", value: String(pageSize)),
            URLQueryItem(name: "sortBy", value: "date_desc"),
        ]
        return components.url
    }

    static func imageURL(for scientificName: String, base: URL) -> URL? {
        guard let encoded = scientificName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return URL(string: "/api/v2/media/image/\(encoded)", relativeTo: base)
    }

    /// Fetches the newest detections, enough to cover the window. The caller
    /// still filters on timestamp, with the parser returned: older ones are
    /// included.
    static func fetchDetections(base: URL, now: Date = Date(), windowMinutes: Int,
                                session: URLSession = .shared) async throws -> (detections: [Detection], parser: TimestampParser) {
        let since = now.addingTimeInterval(-Double(windowMinutes) * 60)
        var detections: [Detection] = []
        var parser = TimestampParser()
        for pageSize in pageSizes {
            guard let url = url(now: now, windowMinutes: windowMinutes, pageSize: pageSize, base: base)
            else { throw URLError(.badURL) }
            // The address is the same all day, so a cached answer would be old.
            let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            detections = try JSONDecoder().decode(DetectionPage.self, from: data).data
            if detections.contains(where: { $0.timestamp == nil }) {
                parser = TimestampParser(calendar: try await ServerClock.calendar(base: base, session: session))
            }
            if covers(detections, since: since, pageSize: pageSize, parser: parser) { break }
        }
        return (detections, parser)
    }

    /// Whether a page, newest first, leaves out nothing heard since `since`.
    static func covers(_ page: [Detection], since: Date, pageSize: Int,
                       parser: TimestampParser = TimestampParser()) -> Bool {
        if page.count < pageSize { return true }
        guard let oldest = page.last.flatMap({ parser.date(of: $0) }) else { return false }
        return oldest < since
    }

    /// Resolves a detection's moment: the RFC 3339 `timestamp` when present,
    /// otherwise `date` + `time` read in `calendar`.
    nonisolated struct TimestampParser {
        let calendar: Calendar
        private let iso: ISO8601DateFormatter

        init(calendar: Calendar = .current) {
            self.calendar = calendar
            iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime]
        }

        func date(of detection: Detection) -> Date? {
            if let stamp = detection.timestamp, let date = iso.date(from: stamp) {
                return date
            }
            let dateParts = detection.date.split(separator: "-").compactMap { Int($0) }
            let timeParts = detection.time.split(separator: ":").compactMap { Int($0) }
            guard dateParts.count == 3, timeParts.count >= 2 else { return nil }
            return calendar.date(from: DateComponents(
                year: dateParts[0], month: dateParts[1], day: dateParts[2],
                hour: timeParts[0], minute: timeParts[1], second: timeParts.count > 2 ? timeParts[2] : 0))
        }
    }

    /// Species heard at or after `since`, most detections first. Ties go to
    /// the species heard most recently, then to common name.
    static func rank(_ detections: [Detection], since: Date, parser: TimestampParser = TimestampParser()) -> [SpeciesCount] {
        var counts: [String: SpeciesCount] = [:]
        for detection in detections {
            guard let when = parser.date(of: detection), when >= since else { continue }
            if var entry = counts[detection.scientificName] {
                entry.count += 1
                entry.lastHeard = max(entry.lastHeard, when)
                counts[detection.scientificName] = entry
            } else {
                counts[detection.scientificName] = SpeciesCount(
                    scientificName: detection.scientificName, commonName: detection.commonName,
                    count: 1, lastHeard: when)
            }
        }
        return counts.values.sorted { lhs, rhs in
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            if lhs.lastHeard != rhs.lastHeard { return lhs.lastHeard > rhs.lastHeard }
            return lhs.commonName < rhs.commonName
        }
    }

    /// The most recently heard species regardless of the window.
    static func mostRecent(_ detections: [Detection], parser: TimestampParser = TimestampParser()) -> SpeciesCount? {
        var best: SpeciesCount?
        for detection in detections {
            guard let when = parser.date(of: detection) else { continue }
            if let current = best, current.lastHeard >= when { continue }
            best = SpeciesCount(scientificName: detection.scientificName, commonName: detection.commonName,
                                count: 1, lastHeard: when)
        }
        return best
    }
}
