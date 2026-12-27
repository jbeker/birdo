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
            WidgetSnapshot(asOf: Date(timeIntervalSince1970: 1_800_000_000), windowMinutes: minutes,
                           ranked: [.init(scientificName: name, commonName: name, count: 1,
                                          lastHeard: Date(timeIntervalSince1970: 1_799_999_000))],
                           fallback: nil)
        }
        let ten = snapshot(10, "Ten"), sixty = snapshot(60, "Sixty")
        ten.save(to: directory)
        sixty.save(to: directory)
        #expect(WidgetSnapshot.load(windowMinutes: 10, from: directory) == ten)
        #expect(WidgetSnapshot.load(windowMinutes: 60, from: directory) == sixty)
        #expect(WidgetSnapshot.load(windowMinutes: 30, from: directory) == nil)
    }
}

@Suite struct TodaySnapshotTests {
    private let asOf = Date(timeIntervalSince1970: 1_800_000_000)

    private func row(_ name: String, count: Int, hourly: [Int]?) -> DailySpeciesSummary {
        DailySpeciesSummary(scientificName: name, commonName: name, speciesCode: nil, count: count,
                            maxConfidence: nil, latestHeard: nil, thumbnailURL: nil, hourlyCounts: hourly)
    }

    private func day(_ counts: [Int: Int]) -> [Int] {
        (0..<24).map { counts[$0] ?? 0 }
    }

    @Test func addsUpTheHoursOfEverySpecies() {
        let snapshot = TodaySnapshot(asOf: asOf, day: "2027-01-15", rows: [
            row("A", count: 9, hourly: day([6: 4, 7: 5])),
            row("B", count: 3, hourly: day([6: 3])),
        ])
        #expect(snapshot.speciesCount == 2)
        #expect(snapshot.detectionCount == 12)
        #expect(snapshot.hourly == day([6: 7, 7: 5]))
        #expect(snapshot.busiestHour == 6)
    }

    @Test func toleratesMissingAndOddHours() {
        let snapshot = TodaySnapshot(asOf: asOf, day: "2027-01-15", rows: [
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

        let snapshot = TodaySnapshot(asOf: asOf, day: "2027-01-15", rows: [row("A", count: 1, hourly: day([5: 1]))])
        #expect(TodaySnapshot.load(day: "2027-01-15", from: directory) == nil)
        snapshot.save(to: directory)
        #expect(TodaySnapshot.load(day: "2027-01-15", from: directory) == snapshot)
        #expect(TodaySnapshot.load(day: "2027-01-16", from: directory) == nil)
    }
}
