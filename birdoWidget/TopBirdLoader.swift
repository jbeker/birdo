//
//  TopBirdLoader.swift
//  birdoWidget
//
//  Fetches the trailing window of detections from BirdNET-Go and ranks the
//  species heard. Falls back to the last good result when offline. Shared by
//  the iOS widgets and the watch complications.
//

import UIKit
import WidgetKit

enum TopBirdLoader {
    static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 40
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()

    /// Finds the headline photo; the last argument is whether the network
    /// may be used for it.
    typealias ImageSource = (WidgetSnapshot, URL, Bool) async -> UIImage?

    static func load(windowMinutes window: Int,
                     image: ImageSource = { _, _, _ in nil }) async -> TopBirdEntry {
        let now = Date()
        guard let base = AppGroup.serverBaseURL else {
            return TopBirdEntry(date: now, snapshot: nil, image: nil, isStale: false, host: "",
                                windowMinutes: window, state: .unconfigured)
        }
        let host = base.host() ?? base.absoluteString
        do {
            let detections = try await DetectionQuery.fetchDetections(
                base: base, now: now, windowMinutes: window, session: session)
            let parser = DetectionQuery.TimestampParser()
            let since = now.addingTimeInterval(-Double(window) * 60)
            let ranked = DetectionQuery.rank(detections, since: since, parser: parser)
            let fallback = ranked.isEmpty ? DetectionQuery.mostRecent(detections, parser: parser) : nil
            let snapshot = WidgetSnapshot(server: base.absoluteString, asOf: now, windowMinutes: window,
                                          ranked: ranked, fallback: fallback)
            snapshot.save()
            return TopBirdEntry(date: now, snapshot: snapshot, image: await image(snapshot, base, true),
                                isStale: false, host: host, windowMinutes: window)
        } catch {
            guard let cached = WidgetSnapshot.load(windowMinutes: window, server: base.absoluteString) else {
                return TopBirdEntry(date: now, snapshot: nil, image: nil, isStale: true,
                                    host: host, windowMinutes: window, state: .unavailable)
            }
            return TopBirdEntry(date: now, snapshot: cached, image: await image(cached, base, false),
                                isStale: true, host: host, windowMinutes: window)
        }
    }
}
