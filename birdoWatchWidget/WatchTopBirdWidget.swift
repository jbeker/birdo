//
//  WatchTopBirdWidget.swift
//  birdoWatchWidget
//
//  "Most Heard" on the watch face: the bird detected most often in the last
//  30 minutes. The name matters most, so counts appear only where they fit.
//

import SwiftUI
import WidgetKit

struct WatchTopBirdWidget: Widget {
    let kind = "WatchTopBirdWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchTopBirdProvider()) { entry in
            WatchTopBirdView(entry: entry)
        }
        .configurationDisplayName("Most Heard")
        .description("The bird heard most often in the last 30 minutes.")
        .supportedFamilies([.accessoryRectangular, .accessoryCorner, .accessoryInline, .accessoryCircular])
    }
}

struct WatchTopBirdView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetLabel) private var showsWidgetLabel
    let entry: TopBirdEntry

    /// Characters that fit on the curve in a corner and around the Infograph
    /// bezel. Estimates; the bezel has nearly half a circle to fill.
    private static let cornerLimit = 18
    private static let bezelLimit = 32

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
            if entry.state == .ranked, let top = entry.ranked.first {
                row(top)
                    .font(.headline)
                    .widgetAccentable()
                ForEach(entry.ranked.dropFirst().prefix(entry.staleText == nil ? 2 : 1)) { species in
                    row(species)
                        .font(.caption)
                }
            } else if let headline = entry.headline {
                Text(headline.commonName)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .widgetAccentable()
                Label("Last heard \(TopBirdEntry.timeText(headline.lastHeard))", systemImage: symbol)
                    .font(.caption)
            } else {
                Label(entry.messageTitle, systemImage: symbol)
                    .font(.headline)
                    .widgetAccentable()
                if let subtitle = entry.subtitle {
                    Text(subtitle)
                        .font(.caption2)
                        .lineLimit(2)
                }
            }
            if let stale = entry.staleText {
                Label(stale, systemImage: "exclamationmark.triangle")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Shown in the Smart Stack; watch faces remove it.
        .containerBackground(Color(red: 0.08, green: 0.30, blue: 0.18).gradient, for: .widget)
    }

    /// Name and count, or the name alone when both do not fit.
    private func row(_ species: DetectionQuery.SpeciesCount) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                Text(species.commonName)
                Spacer(minLength: 0)
                Text(species.count, format: .number)
                    .monospacedDigit()
            }
            Text(species.commonName)
                .minimumScaleFactor(0.7)
        }
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(species.commonName), \(species.count) detections")
    }

    private var corner: some View {
        Image(systemName: symbol)
            .font(.title2)
            .widgetAccentable()
            .accessibilityLabel(spokenLabel)
            .widgetLabel(labelText(limit: Self.cornerLimit))
            .containerBackground(for: .widget) { AccessoryWidgetBackground() }
    }

    /// The name goes on the curve around the circle. Only the top slot on
    /// faces like Infograph has one; elsewhere the circle is too small for a
    /// name, so it holds the symbol alone.
    private var circular: some View {
        VStack(spacing: -1) {
            Image(systemName: symbol)
                .font(.title3)
            if showsWidgetLabel, entry.state == .ranked, let top = entry.ranked.first {
                Text(top.count, format: .number)
                    .font(.caption.bold().monospacedDigit())
            }
        }
        .widgetAccentable()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .widgetLabel(labelText(limit: Self.bezelLimit))
        .containerBackground(for: .widget) { AccessoryWidgetBackground() }
    }

    private var inline: some View {
        ViewThatFits(in: .horizontal) {
            if let detail {
                Label("\(title) · \(detail)", systemImage: symbol)
            }
            Label(title, systemImage: symbol)
            Label(BirdName.fitting(title, limit: 0), systemImage: symbol)
        }
        .containerBackground(for: .widget) { }
    }

    // MARK: - Text

    /// The bird's name, or what is wrong when there is none.
    private var title: String {
        entry.headline?.commonName ?? entry.messageTitle
    }

    /// Count, or the time a quiet yard was last heard from.
    private var detail: String? {
        guard let headline = entry.headline else { return nil }
        switch entry.state {
        case .ranked: return headline.count.formatted()
        case .quiet: return String(localized: "last \(TopBirdEntry.timeText(headline.lastHeard))")
        case .unconfigured, .unavailable: return nil
        }
    }

    /// Text for a curved label. A quiet yard adds the time when there is
    /// room; a count never appears here.
    private func labelText(limit: Int) -> String {
        guard entry.headline != nil else { return entry.messageTitle }
        if entry.state == .quiet, let detail {
            let withTime = "\(title) · \(detail)"
            if withTime.count <= limit { return withTime }
        }
        return BirdName.fitting(title, limit: limit)
    }

    private var symbol: String {
        if entry.staleText != nil { return "exclamationmark.triangle.fill" }
        switch entry.state {
        case .ranked: return "bird.fill"
        case .quiet: return "zzz"
        case .unconfigured, .unavailable: return entry.messageSymbol
        }
    }

    private var spokenLabel: String {
        [title, detail, entry.staleText].compactMap(\.self).joined(separator: ", ")
    }
}

#Preview("Rectangular", as: .accessoryRectangular) {
    WatchTopBirdWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.denseSample
    TopBirdEntry.quietSample
}

#Preview("Corner", as: .accessoryCorner) {
    WatchTopBirdWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.denseSample
    TopBirdEntry.quietSample
}

#Preview("Circular", as: .accessoryCircular) {
    WatchTopBirdWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.quietSample
}

#Preview("Inline", as: .accessoryInline) {
    WatchTopBirdWidget()
} timeline: {
    TopBirdEntry.sample
    TopBirdEntry.denseSample
    TopBirdEntry.quietSample
}
