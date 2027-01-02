//
//  HeardTime.swift
//  birdo
//
//  Clock times on the device, for results that can be from another day: an old
//  widget, or the day so far at a server in another time zone.
//

import Foundation

nonisolated enum HeardTime {
    /// The time alone on the day of `now`, with the weekday in the week around
    /// it, and the date alone beyond that: "3:14 PM", "Fri 3:14 PM", "Dec 18".
    static func text(_ date: Date, now: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        switch abs(days) {
        case 0: return date.formatted(style.hour().minute())
        case 1..<7: return date.formatted(style.weekday(.abbreviated).hour().minute())
        default: return date.formatted(style.month(.abbreviated).day())
        }
    }
}
