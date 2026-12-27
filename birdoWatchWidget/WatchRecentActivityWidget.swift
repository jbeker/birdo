//
//  WatchRecentActivityWidget.swift
//  birdoWatchWidget
//
//  "Recent Activity" on the watch face: how much was heard in the last
//  30 minutes, and how many species it came from.
//

import SwiftUI
import WidgetKit

struct WatchRecentActivityWidget: Widget {
    let kind = "WatchRecentActivityWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchTopBirdProvider()) { entry in
            WatchRecentActivityView(entry: entry)
        }
        .configurationDisplayName("Recent Activity")
        .description("Detections and species heard in the last 30 minutes.")
        .supportedFamilies([.accessoryRectangular, .accessoryCorner, .accessoryInline, .accessoryCircular])
    }
}

struct WatchRecentActivityView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TopBirdEntry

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
        VStack(alignment: .leading, spacing: 1) {
            switch entry.state {
            case .ranked:
                ViewThatFits(in: .horizontal) {
                    Text("\(heard) · \(species)")
                    Text(heard)
                }
                .font(.headline)
                .lineLimit(1)
                .widgetAccentable()
                ForEach(entry.ranked.prefix(entry.staleText == nil ? 2 : 1)) { species in
                    WatchSpeciesCountRow(species: species)
                        .font(.caption)
                }
            case .quiet:
                Text("Quiet for \(WatchTopBirdProvider.windowMinutes) min")
                    .font(.headline)
                    .widgetAccentable()
                if let last = entry.headline {
                    Text(last.commonName)
                        .font(.caption)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    // Three lines fit; the age of the data matters more.
                    if entry.staleText == nil {
                        Text("Last heard \(TopBirdEntry.timeText(last.lastHeard))")
                            .font(.caption)
                    }
                }
            case .unconfigured, .unavailable:
                WatchMessage(title: entry.messageTitle, symbol: entry.messageSymbol, subtitle: entry.subtitle)
            }
            if let stale = entry.staleText {
                WatchStaleLabel(text: stale)
            }
        }
        .rectangularComplication()
    }

    private var corner: some View {
        Group {
            if hasData {
                Text(entry.detectionCount, format: .number)
                    .font(.title2.monospacedDigit())
                    .minimumScaleFactor(0.5)
            } else {
                Image(systemName: entry.messageSymbol)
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
                .font(hasData ? .caption : .title3)
            if hasData {
                Text(entry.detectionCount, format: .number)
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
            // Without a bird to report, the second half would repeat the first.
            if entry.headline != nil {
                Label("\(title) · \(labelText)", systemImage: symbol)
            }
            Label(title, systemImage: symbol)
        }
        .containerBackground(for: .widget) { }
    }

    // MARK: - Text

    private var hasData: Bool {
        entry.state == .ranked || entry.state == .quiet
    }

    private var heard: String {
        String(localized: "\(entry.detectionCount) heard")
    }

    private var species: String {
        String(localized: "\(entry.ranked.count) species")
    }

    private var title: String {
        entry.state == .ranked ? heard : entry.messageTitle
    }

    /// Goes with the count, on a curve where there is one. The age of an old
    /// result comes first: a bare number cannot show it.
    private var labelText: String {
        entry.staleText ?? entry.shortSubtitle ?? species
    }

    private var symbol: String {
        entry.staleText == nil ? entry.messageSymbol : "exclamationmark.triangle.fill"
    }

    private var spokenLabel: String {
        guard hasData else { return entry.messageTitle }
        return [heard, entry.shortSubtitle ?? species, entry.staleText].compactMap(\.self).joined(separator: ", ")
    }
}

#Preview("Rectangular", as: .accessoryRectangular) {
    WatchRecentActivityWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.denseSample
    TopBirdEntry.quietSample
}

#Preview("Corner", as: .accessoryCorner) {
    WatchRecentActivityWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.denseSample
    TopBirdEntry.quietSample
}

#Preview("Circular", as: .accessoryCircular) {
    WatchRecentActivityWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.denseSample
    TopBirdEntry.quietSample
}

#Preview("Inline", as: .accessoryInline) {
    WatchRecentActivityWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.denseSample
    TopBirdEntry.quietSample
}
