//
//  WatchTodayWidget.swift
//  birdoWatchWidget
//
//  "Today" on the watch face: species heard since midnight, with a chart of
//  detections by hour where there is room.
//

import SwiftUI
import WidgetKit

struct WatchTodayWidget: Widget {
    let kind = "WatchTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchTodayProvider()) { entry in
            WatchTodayComplicationView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("Species heard today, and when birds were busiest.")
        .supportedFamilies([.accessoryRectangular, .accessoryCorner, .accessoryInline, .accessoryCircular])
    }
}

struct WatchTodayComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchTodayEntry

    var body: some View {
        switch family {
        case .accessoryCorner: corner
        case .accessoryCircular: circular
        case .accessoryInline: inline
        default: rectangular
        }
    }

    // MARK: - Families

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let snapshot = entry.snapshot {
                Text(title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .widgetAccentable()
                if let busiest = snapshot.busiestHour {
                    HourlyChart(hourly: snapshot.hourly)
                        .accessibilityElement()
                        .accessibilityLabel("Busiest around \(Self.hourText(busiest))")
                } else if snapshot.detectionCount == 0 {
                    Text("Nothing heard yet today")
                        .font(.caption)
                } else {
                    Text("\(snapshot.detectionCount) detections")
                        .font(.caption)
                }
            } else {
                WatchMessage(title: title, symbol: symbol, subtitle: entry.problem.problem(host: entry.host))
            }
            if let stale = entry.staleText {
                WatchStaleLabel(text: stale)
            }
        }
        .rectangularComplication()
    }

    private var corner: some View {
        Group {
            if let snapshot = entry.snapshot {
                Text(snapshot.speciesCount, format: .number)
                    .font(.title2.monospacedDigit())
                    .minimumScaleFactor(0.5)
            } else {
                Image(systemName: symbol)
                    .font(.title2)
            }
        }
        .widgetAccentable()
        .accessibilityLabel(spokenLabel)
        .widgetLabel(labelText)
        .containerBackground(for: .widget) { AccessoryWidgetBackground() }
    }

    private var circular: some View {
        VStack(spacing: -1) {
            Image(systemName: symbol)
                .font(entry.snapshot == nil ? .title3 : .caption)
            if let snapshot = entry.snapshot {
                Text(snapshot.speciesCount, format: .number)
                    .font(.title3.bold().monospacedDigit())
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
        }
        .widgetAccentable()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .widgetLabel(labelText)
        .containerBackground(for: .widget) { AccessoryWidgetBackground() }
    }

    private var inline: some View {
        ViewThatFits(in: .horizontal) {
            if let stale = entry.staleText {
                Label("\(title) · \(stale)", systemImage: symbol)
            }
            Label(title, systemImage: symbol)
        }
        .containerBackground(for: .widget) { }
    }

    // MARK: - Text

    private var title: String {
        guard let snapshot = entry.snapshot else { return entry.problem.messageTitle }
        return String(localized: "\(snapshot.speciesCount) species today")
    }

    /// Goes with the count on a curve. The age of an old result comes first:
    /// a bare number cannot show it.
    private var labelText: String {
        if let stale = entry.staleText { return stale }
        return entry.snapshot == nil ? title : String(localized: "species today")
    }

    private var symbol: String {
        if entry.snapshot == nil { return entry.problem.messageSymbol }
        return entry.staleText == nil ? "bird.fill" : "exclamationmark.triangle.fill"
    }

    private var spokenLabel: String {
        [title, entry.staleText].compactMap(\.self).joined(separator: ", ")
    }

    /// An hour of the server's day, like the bars of the chart.
    private static func hourText(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour())
    }
}

/// One bar for each hour of the day, midnight at the left. Hours without
/// detections keep a dot, so the empty ones still mark the time of day.
private struct HourlyChart: View {
    let hourly: [Int]
    private static let minimumHeight: CGFloat = 2

    var body: some View {
        GeometryReader { geometry in
            let tallest = CGFloat(max(hourly.max() ?? 0, 1))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(hourly.indices, id: \.self) { hour in
                    let height = geometry.size.height * CGFloat(hourly[hour]) / tallest
                    RoundedRectangle(cornerRadius: 1)
                        .frame(height: max(height, Self.minimumHeight))
                        .opacity(hourly[hour] == 0 ? 0.35 : 1)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .widgetAccentable()
    }
}

#Preview("Rectangular", as: .accessoryRectangular) {
    WatchTodayWidget()
} timeline: {
    WatchTodayEntry.sample
    WatchTodayEntry(date: .now, problem: .unconfigured)
}

#Preview("Corner", as: .accessoryCorner) {
    WatchTodayWidget()
} timeline: {
    WatchTodayEntry.sample
    WatchTodayEntry(date: .now, problem: .unconfigured)
}

#Preview("Circular", as: .accessoryCircular) {
    WatchTodayWidget()
} timeline: {
    WatchTodayEntry.sample
    WatchTodayEntry(date: .now, problem: .unconfigured)
}

#Preview("Inline", as: .accessoryInline) {
    WatchTodayWidget()
} timeline: {
    WatchTodayEntry.sample
    WatchTodayEntry(date: .now, problem: .unconfigured)
}
