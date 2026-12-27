//
//  TopBirdProvider.swift
//  birdoWidget
//
//  Timelines for the iOS widgets. TopBirdLoader does the fetching.
//

import WidgetKit

struct TopBirdProvider: AppIntentTimelineProvider {
    /// Text-only widgets skip the species photo download.
    var loadsImage = true

    func placeholder(in context: Context) -> TopBirdEntry {
        .sample
    }

    func snapshot(for configuration: TopBirdConfigurationIntent, in context: Context) async -> TopBirdEntry {
        if context.isPreview {
            return .sample
        }
        return await load(configuration)
    }

    func timeline(for configuration: TopBirdConfigurationIntent, in context: Context) async -> Timeline<TopBirdEntry> {
        let entry = await load(configuration)
        let minutes: Int
        switch entry.state {
        case .unconfigured: minutes = 60
        case .unavailable: minutes = 5
        case .ranked, .quiet: minutes = entry.isStale ? 5 : max(5, entry.windowMinutes)
        }
        let refresh = Date().addingTimeInterval(Double(minutes) * 60)
        return Timeline(entries: [entry], policy: .after(refresh))
    }

    private func load(_ configuration: TopBirdConfigurationIntent) async -> TopBirdEntry {
        await TopBirdLoader.load(windowMinutes: configuration.window.minutes) { snapshot, base, allowNetwork in
            guard loadsImage, let headline = snapshot.headline else { return nil }
            return await WidgetImageCache.image(for: headline.scientificName, base: base,
                                                session: TopBirdLoader.session, allowNetwork: allowNetwork)
        }
    }
}
