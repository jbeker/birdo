//
//  ServerClockTests.swift
//  sharedTests
//

import Foundation
import Testing

private func calendar(_ zone: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone)!
    return calendar
}

@Suite struct ServerClockTests {
    @Test(arguments: [("2027-01-02T05:49:25-05:00", -18000), ("2027-01-02T16:19:25+05:30", 19800),
                      ("2027-01-02T10:49:25Z", 0)])
    func readsTheOffset(timestamp: String, offset: Int) {
        #expect(ServerClock.utcOffset(of: timestamp) == offset)
        let server = ServerClock.calendar(timestamp: timestamp, device: calendar("Asia/Tokyo"))
        #expect(server.timeZone.secondsFromGMT() == offset)
    }

    @Test(arguments: [nil, "", "garbage", "2027-01-02T05:49:25"])
    func usesTheDeviceZoneWithoutAUsableTime(timestamp: String?) {
        let device = calendar("Europe/Vienna")
        #expect(ServerClock.calendar(timestamp: timestamp, device: device).timeZone == device.timeZone)
    }

    /// So that times before a clock change on the same day stay right.
    @Test func keepsTheDeviceZoneWhenItAgrees() {
        let device = calendar("America/New_York")
        #expect(ServerClock.calendar(timestamp: "2027-07-02T05:49:25-04:00", device: device).timeZone == device.timeZone)
    }

    /// Two in the morning in Vienna is still the evening before in New York.
    @Test func serverDayAndTimesOnATrip() throws {
        let device = calendar("Europe/Vienna")
        let now = try #require(device.date(from: DateComponents(year: 2027, month: 1, day: 2, hour: 2)))
        let server = ServerClock.calendar(timestamp: "2027-01-01T20:00:00-05:00", device: device)
        #expect(DailySummaryQuery.dateString(for: now, calendar: server) == "2027-01-01")
        #expect(DailySummaryQuery.time("19:30:00", on: now, calendar: server) == now.addingTimeInterval(-1800))
    }
}
