//
//  WatchSupportTests.swift
//  sharedTests
//

import Foundation
import Testing

@Suite struct BirdNameTests {
    @Test func keepsNamesThatFit() {
        #expect(BirdName.fitting("Northern Cardinal", limit: 17) == "Northern Cardinal")
    }

    @Test func dropsLeadingWordsUntilItFits() {
        #expect(BirdName.fitting("White-throated Sparrow", limit: 18) == "Sparrow")
        #expect(BirdName.fitting("Northern Rough-winged Swallow", limit: 22) == "Rough-winged Swallow")
    }

    @Test func alwaysKeepsTheLastWord() {
        #expect(BirdName.fitting("Chuck-will's-widow", limit: 5) == "Chuck-will's-widow")
        #expect(BirdName.fitting("Blue Jay", limit: 0) == "Jay")
        #expect(BirdName.fitting("", limit: 5) == "")
    }

    /// The kind of bird comes first in French and Spanish.
    @Test func cutsOtherLanguagesAtTheEnd() {
        #expect(BirdName.fitting("Mésange charbonnière", limit: 18) == "Mésange charbonni…")
        #expect(BirdName.fitting("Carbonero garrapinos", limit: 11) == "Carbonero…")
        #expect(BirdName.fitting("Mésange bleue", limit: 18) == "Mésange bleue")
    }

    @Test func findsTheKindInEnglishNamesOnly() {
        #expect(BirdName.kind(of: "Eastern Screech-Owl") == "Screech-Owl")
        #expect(BirdName.kind(of: "Chuck-will’s-widow") == "Chuck-will’s-widow")
        #expect(BirdName.kind(of: "Mésange charbonnière") == nil)
        #expect(BirdName.kind(of: "Not set up") == nil)
        #expect(BirdName.kind(of: "") == nil)
    }
}

@Suite struct WatchSettingsTests {
    @Test func survivesTheTripAsADictionary() {
        let settings = WatchSettings(serverURL: "https://birds.example.com", demoMode: true)
        #expect(WatchSettings(message: settings.message) == settings)
    }

    @Test func clearedServerIsStillAMessage() {
        let settings = WatchSettings(serverURL: "", demoMode: false)
        #expect(WatchSettings(message: settings.message) == settings)
    }

    @Test func rejectsOtherMessages() {
        #expect(WatchSettings(message: [:]) == nil)
        #expect(WatchSettings(message: WatchSettings.request) == nil)
    }

    @Test func storesAndReadsBack() throws {
        let suite = "WatchSettingsTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(WatchSettings.stored(in: defaults) == WatchSettings(serverURL: "", demoMode: false))
        let settings = WatchSettings(serverURL: "https://birds.example.com", demoMode: true)
        settings.store(in: defaults)
        #expect(WatchSettings.stored(in: defaults) == settings)
    }
}

@Suite struct WidgetSnapshotTests {
    @Test func windowLengthsDoNotShareACache() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("WidgetSnapshotTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        func snapshot(_ minutes: Int, _ name: String) -> WidgetSnapshot {
            WidgetSnapshot(server: "https://a.example.com", asOf: Date(timeIntervalSince1970: 1_800_000_000), windowMinutes: minutes,
                           ranked: [.init(scientificName: name, commonName: name, count: 1,
                                          lastHeard: Date(timeIntervalSince1970: 1_799_999_000))],
                           fallback: nil)
        }
        let ten = snapshot(10, "Ten"), sixty = snapshot(60, "Sixty")
        ten.save(to: directory)
        sixty.save(to: directory)
        #expect(WidgetSnapshot.load(windowMinutes: 10, server: ten.server, from: directory) == ten)
        #expect(WidgetSnapshot.load(windowMinutes: 60, server: ten.server, from: directory) == sixty)
        #expect(WidgetSnapshot.load(windowMinutes: 30, server: ten.server, from: directory) == nil)
        #expect(WidgetSnapshot.load(windowMinutes: 10, server: "https://b.example.com", from: directory) == nil)
    }
}

@Suite struct TodaySnapshotTests {
    private let asOf = Date(timeIntervalSince1970: 1_800_000_000)  // 3 AM on January 15 in New York
    private let server = "https://a.example.com"
    private let newYork = ServerClock.calendar(timestamp: "2027-01-15T03:00:00-05:00", device: .current)

    private func row(_ name: String, count: Int, hourly: [Int]?) -> DailySpeciesSummary {
        DailySpeciesSummary(scientificName: name, commonName: name, speciesCode: nil, count: count,
                            maxConfidence: nil, latestHeard: nil, thumbnailURL: nil, hourlyCounts: hourly)
    }

    private func day(_ counts: [Int: Int]) -> [Int] {
        (0..<24).map { counts[$0] ?? 0 }
    }

    @Test func addsUpTheHoursOfEverySpecies() {
        let snapshot = TodaySnapshot(server: server, asOf: asOf, calendar: newYork, rows: [
            row("A", count: 9, hourly: day([6: 4, 7: 5])),
            row("B", count: 3, hourly: day([6: 3])),
        ])
        #expect(snapshot.speciesCount == 2)
        #expect(snapshot.detectionCount == 12)
        #expect(snapshot.hourly == day([6: 7, 7: 5]))
        #expect(snapshot.busiestHour == 6)
    }

    @Test func toleratesMissingAndOddHours() {
        let snapshot = TodaySnapshot(server: server, asOf: asOf, calendar: newYork, rows: [
            row("A", count: 5, hourly: []),
            row("B", count: 2, hourly: nil),
            row("C", count: 1, hourly: Array(repeating: 0, count: 30)),
        ])
        #expect(snapshot.detectionCount == 8)
        #expect(snapshot.hourly == day([:]))
        #expect(snapshot.busiestHour == nil)
    }

    @Test func doesNotShowYesterdayAsToday() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TodaySnapshotTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let snapshot = TodaySnapshot(server: server, asOf: asOf, calendar: newYork, rows: [row("A", count: 1, hourly: day([5: 1]))])
        let midnight = asOf.addingTimeInterval(21 * 3600)
        #expect(snapshot.dayEnds == midnight)
        #expect(TodaySnapshot.load(now: asOf, server: server, from: directory) == nil)
        snapshot.save(to: directory)
        #expect(TodaySnapshot.load(now: midnight.addingTimeInterval(-1), server: server, from: directory) == snapshot)
        #expect(TodaySnapshot.load(now: midnight, server: server, from: directory) == nil)
        #expect(TodaySnapshot.load(now: asOf, server: "https://b.example.com", from: directory) == nil)
    }
}

@Suite struct HeardTimeTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }()

    private func text(_ day: Int, _ hour: Int, now: (day: Int, hour: Int)) throws -> String {
        func date(_ day: Int, _ hour: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: 14)))
        }
        return HeardTime.text(try date(day, hour), now: try date(now.day, now.hour), calendar: calendar,
                              locale: Locale(identifier: "en_US"))
            .replacingOccurrences(of: "\u{202F}", with: " ")
    }

    @Test func timeAloneOnTheSameDay() throws {
        #expect(try text(27, 15, now: (27, 16)) == "3:14 PM")
    }

    @Test func addsTheDayOnceItHasEnded() throws {
        #expect(try text(25, 15, now: (27, 16)) == "Fri 3:14 PM")
        #expect(try text(26, 23, now: (27, 0)) == "Sat 11:14 PM")
    }

    @Test func dateAloneAfterAWeek() throws {
        #expect(try text(20, 15, now: (27, 16)) == "Dec 20")
    }
}
