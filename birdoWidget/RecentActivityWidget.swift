//
//  RecentActivityWidget.swift
//  birdoWidget
//
//  "Recent Activity": detection and species counts for a trailing window,
//  then as many ranked species as fit. Text only, for displays where a
//  small widget is large enough to read dense type.
//

import SwiftUI
import WidgetKit

struct RecentActivityWidget: Widget {
    let kind = "RecentActivityWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: TopBirdConfigurationIntent.self,
                               provider: TopBirdProvider(loadsImage: false)) { entry in
            RecentActivityWidgetView(entry: entry)
        }
        .configurationDisplayName("Recent Activity")
        .description("Detections and species heard in the last few minutes.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct RecentActivityWidgetView: View {
    let entry: TopBirdEntry

    /// Inset used in place of the system margins, which are wider than
    /// this layout can spare.
    private static let inset: CGFloat = 10
    /// Height of one species row, including spacing. Row fonts are fixed
    /// sizes so this stays accurate.
    private static let rowHeight: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            switch entry.state {
            case .ranked, .quiet:
                header
                Divider()
                if entry.state == .ranked {
                    rows
                } else {
                    quietBody
                }
            case .unconfigured, .unavailable:
                messageBody
            }
        }
        .padding(Self.inset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(.background, for: .widget)
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 6) {
            Image(systemName: "bird.fill")
                .font(.system(size: 24))
                .foregroundStyle(.tint)
                .widgetAccentable()
            Text("\(entry.detectionCount)")
                .font(.system(size: 34, weight: .light).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .widgetAccentable()
                .accessibilityLabel("\(entry.detectionCount) detections")
        }
        .frame(height: 38)
    }

    // MARK: - Rows

    private var rows: some View {
        GeometryReader { geometry in
            let fit = Int(geometry.size.height / Self.rowHeight)
            let stale = entry.staleText
            let count = max(0, fit - (stale == nil ? 0 : 1))
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(entry.ranked.prefix(count).enumerated()), id: \.element.id) { index, species in
                    row(rank: index + 1, species: species)
                }
                if let stale {
                    footer(stale)
                }
            }
        }
    }

    private func row(rank: Int, species: DetectionQuery.SpeciesCount) -> some View {
        HStack(spacing: 4) {
            Text("\(rank)")
                .font(.system(size: 9).monospacedDigit())
                .foregroundStyle(.tertiary)
                .frame(width: 12, alignment: .trailing)
            Text(species.commonName)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 4)
            Text("\(species.count)")
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .frame(height: Self.rowHeight)
    }

    private func footer(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle")
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .frame(height: Self.rowHeight)
    }

    // MARK: - Other states

    private var quietBody: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Nothing heard in the last \(entry.windowMinutes) min")
                .font(.system(size: 11, weight: .semibold))
            if let headline = entry.headline {
                Text("Last: \(headline.commonName) at \(TopBirdEntry.timeText(headline.lastHeard))")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if let stale = entry.staleText {
                footer(stale)
            }
        }
        .lineLimit(2)
    }

    private var messageBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer(minLength: 0)
            Label(entry.messageTitle, systemImage: entry.messageSymbol)
                .font(.headline)
            if let subtitle = entry.subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
    }
}

#Preview("Dense", as: .systemSmall) {
    RecentActivityWidget()
} timeline: {
    TopBirdEntry.denseSample
}

#Preview("Quiet", as: .systemSmall) {
    RecentActivityWidget()
} timeline: {
    TopBirdEntry.quietSample
}
