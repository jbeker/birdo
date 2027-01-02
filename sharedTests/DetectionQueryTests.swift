//
//  DetectionQueryTests.swift
//  sharedTests
//

import Foundation
import Testing

private let eastern: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
}()

private func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int, _ s: Int = 0) -> Date {
    eastern.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi, second: s))!
}

private func detection(_ id: Int, _ scientific: String, _ common: String, at when: Date,
                       withTimestamp: Bool = true) -> Detection {
    let parts = eastern.dateComponents([.year, .month, .day, .hour, .minute, .second], from: when)
    let stamp = ISO8601DateFormatter()
    stamp.timeZone = eastern.timeZone
    stamp.formatOptions = [.withInternetDateTime]
    return Detection(
        id: id,
        date: String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!),
        time: String(format: "%02d:%02d:%02d", parts.hour!, parts.minute!, parts.second!),
        timestamp: withTimestamp ? stamp.string(from: when) : nil,
        scientificName: scientific, commonName: common, speciesCode: nil, confidence: 0.9)
}

@Suite struct DetectionRequestTests {
    /// The server's own date for every moment in the window has to be asked
    /// for, wherever the server is.
    @Test(arguments: [-12, -5, 0, 1, 14])
    func daysCoverTheWindowInEveryTimeZone(offset: Int) {
        var server = Calendar(identifier: .gregorian)
        server.timeZone = TimeZone(secondsFromGMT: offset * 3600)!
        for hour in 0..<24 {
            let now = date(2027, 1, 1, hour, 5)
            let days = DetectionQuery.dayRange(now: now, windowMinutes: 60)
            for moment in [now.addingTimeInterval(-3600), now] {
                let parts = server.dateComponents([.year, .month, .day], from: moment)
                let day = String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
                #expect(days.start <= day && day <= days.end)
            }
        }
    }

    @Test func requestURL() throws {
        let base = URL(string: "https://birds.example.com")!
        let url = try #require(DetectionQuery.url(now: date(2027, 1, 2, 5, 49), windowMinutes: 15,
                                                  pageSize: 200, base: base))
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(url.path() == "/api/v2/detections")
        #expect(items == [
            URLQueryItem(name: "start_date", value: "2027-01-01"),
            URLQueryItem(name: "end_date", value: "2027-01-03"),
            URLQueryItem(name: "numResults", value: "200"),
            URLQueryItem(name: "sortBy", value: "date_desc"),
        ])
    }

    @Test func largerPageOnlyWhenTheWindowOverflows() {
        let now = date(2027, 1, 2, 5, 49)
        let since = now.addingTimeInterval(-900)
        let recent = detection(2, "A a", "Alpha", at: now.addingTimeInterval(-60))
        let old = detection(1, "B b", "Beta", at: now.addingTimeInterval(-1000))
        #expect(DetectionQuery.covers([recent, old], since: since, pageSize: 2))
        #expect(!DetectionQuery.covers([recent, recent], since: since, pageSize: 2))
        #expect(DetectionQuery.covers([recent], since: since, pageSize: 2))
        #expect(DetectionQuery.covers([], since: since, pageSize: 2))
    }

    @Test func imageURLEncodesSpaces() {
        let base = URL(string: "https://birds.example.com")!
        let url = DetectionQuery.imageURL(for: "Spinus tristis", base: base)
        #expect(url?.absoluteString == "https://birds.example.com/api/v2/media/image/Spinus%20tristis")
    }
}

@Suite struct RankingTests {
    let now = date(2026, 9, 13, 15, 50)
    var parser: DetectionQuery.TimestampParser { .init(calendar: eastern) }

    @Test func countsWithinWindowOnly() {
        let detections = [
            detection(1, "Spinus tristis", "American Goldfinch", at: now.addingTimeInterval(-60)),
            detection(2, "Spinus tristis", "American Goldfinch", at: now.addingTimeInterval(-300)),
            detection(3, "Cardinalis cardinalis", "Northern Cardinal", at: now.addingTimeInterval(-120)),
            detection(4, "Cardinalis cardinalis", "Northern Cardinal", at: now.addingTimeInterval(-3000)),  // outside
        ]
        let ranked = DetectionQuery.rank(detections, since: now.addingTimeInterval(-900), parser: parser)
        #expect(ranked.map(\.scientificName) == ["Spinus tristis", "Cardinalis cardinalis"])
        #expect(ranked.map(\.count) == [2, 1])
        #expect(ranked[0].lastHeard == now.addingTimeInterval(-60))
    }

    /// A phone in Vienna showing a server in New York.
    @Test func rankingIgnoresTheDeviceTimeZone() {
        var vienna = Calendar(identifier: .gregorian)
        vienna.timeZone = TimeZone(identifier: "Europe/Vienna")!
        let heard = detection(1, "Bubo virginianus", "Great Horned Owl", at: now.addingTimeInterval(-60))
        let ranked = DetectionQuery.rank([heard], since: now.addingTimeInterval(-900), parser: .init(calendar: vienna))
        #expect(ranked.map(\.count) == [1])
    }

    @Test func tiesGoToMostRecent() {
        let detections = [
            detection(1, "A a", "Alpha", at: now.addingTimeInterval(-500)),
            detection(2, "B b", "Beta", at: now.addingTimeInterval(-100)),
        ]
        let ranked = DetectionQuery.rank(detections, since: now.addingTimeInterval(-900), parser: parser)
        #expect(ranked.map(\.commonName) == ["Beta", "Alpha"])
    }

    @Test func fallsBackToDateAndTimeWhenTimestampMissing() throws {
        let when = now.addingTimeInterval(-90)
        let d = detection(1, "A a", "Alpha", at: when, withTimestamp: false)
        #expect(d.timestamp == nil)
        let parsed = try #require(parser.date(of: d))
        #expect(parsed == when)
    }

    @Test func mostRecentIgnoresWindow() throws {
        let detections = [
            detection(1, "A a", "Alpha", at: now.addingTimeInterval(-5000)),
            detection(2, "B b", "Beta", at: now.addingTimeInterval(-2000)),
        ]
        let recent = try #require(DetectionQuery.mostRecent(detections, parser: parser))
        #expect(recent.commonName == "Beta")
        #expect(DetectionQuery.rank(detections, since: now.addingTimeInterval(-900), parser: parser).isEmpty)
    }

    @Test func decodesServerEnvelope() throws {
        let json = """
        {"data":[{"id":84567,"date":"2026-09-13","time":"15:45:17","timestamp":"2026-09-13T15:45:17-04:00",
        "speciesCode":"amegfi","scientificName":"Spinus tristis","commonName":"American Goldfinch","confidence":0.28}],
        "total":221,"limit":2,"offset":0}
        """
        let page = try JSONDecoder().decode(DetectionPage.self, from: Data(json.utf8))
        #expect(page.data.count == 1)
        #expect(page.total == 221)
        #expect(parser.date(of: page.data[0]) == date(2026, 9, 13, 15, 45, 17))
    }
}
