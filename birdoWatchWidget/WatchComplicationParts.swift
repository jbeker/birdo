//
//  WatchComplicationParts.swift
//  birdoWatchWidget
//
//  Pieces the rectangular complications have in common.
//

import SwiftUI
import WidgetKit

extension View {
    /// Fills the rectangle. The color shows in the Smart Stack; watch faces
    /// remove it.
    func rectangularComplication() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(Color(red: 0.08, green: 0.30, blue: 0.18).gradient, for: .widget)
    }
}

/// Name and count, or the name alone when both do not fit.
struct WatchSpeciesCountRow: View {
    let species: DetectionQuery.SpeciesCount

    var body: some View {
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
}

/// Stands in for the data when there is none to show.
struct WatchMessage: View {
    let title: String
    let symbol: String
    let subtitle: String?

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.headline)
            .widgetAccentable()
        if let subtitle {
            Text(subtitle)
                .font(.caption2)
                .lineLimit(2)
        }
    }
}

/// Marks a result as old, with the time it dates from.
struct WatchStaleLabel: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }
}
