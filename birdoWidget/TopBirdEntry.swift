//
//  TopBirdEntry.swift
//  birdoWidget
//

import UIKit
import WidgetKit

struct TopBirdEntry: TimelineEntry {
    enum State {
        case unconfigured   // no server saved yet
        case unavailable    // fetch failed and nothing cached
        case ranked         // birds heard in the window
        case quiet          // nothing in the window; showing the last bird heard
    }

    var date: Date
    var state: State
    var windowMinutes: Int
    var ranked: [DetectionQuery.SpeciesCount]
    var headline: DetectionQuery.SpeciesCount?
    var image: UIImage?
    var asOf: Date
    var isStale: Bool
    var host: String

    init(date: Date, snapshot: WidgetSnapshot?, image: UIImage?, isStale: Bool, host: String,
         windowMinutes: Int, state: State? = nil) {
        self.date = date
        self.windowMinutes = windowMinutes
        ranked = snapshot?.ranked ?? []
        headline = snapshot?.headline
        self.image = image
        asOf = snapshot?.asOf ?? date
        self.isStale = isStale
        self.host = host
        if let state {
            self.state = state
        } else if let snapshot {
            self.state = snapshot.ranked.isEmpty ? .quiet : .ranked
        } else {
            self.state = .unavailable
        }
    }

    /// Sample data for the widget gallery and placeholders.
    static var sample: TopBirdEntry {
        let now = Date()
        let ranked = [
            DetectionQuery.SpeciesCount(scientificName: "Cardinalis cardinalis", commonName: "Northern Cardinal",
                                        count: 12, lastHeard: now.addingTimeInterval(-40)),
            DetectionQuery.SpeciesCount(scientificName: "Poecile carolinensis", commonName: "Carolina Chickadee",
                                        count: 7, lastHeard: now.addingTimeInterval(-200)),
            DetectionQuery.SpeciesCount(scientificName: "Cyanocitta cristata", commonName: "Blue Jay",
                                        count: 3, lastHeard: now.addingTimeInterval(-500)),
        ]
        let snapshot = WidgetSnapshot(server: "", asOf: now, windowMinutes: 15, ranked: ranked, fallback: nil)
        return TopBirdEntry(date: now, snapshot: snapshot, image: nil, isStale: false,
                            host: "birdnet.example.com", windowMinutes: 15)
    }

    /// A busy window, for checking how many rows the dense layout fits.
    static var denseSample: TopBirdEntry {
        let now = Date()
        let names: [(String, String, Int)] = [
            ("Baeolophus bicolor", "Tufted Titmouse", 13),
            ("Zonotrichia albicollis", "White-throated Sparrow", 10),
            ("Thryothorus ludovicianus", "Carolina Wren", 9),
            ("Spinus tristis", "American Goldfinch", 9),
            ("Melanerpes carolinus", "Red-bellied Woodpecker", 8),
            ("Catharus guttatus", "Hermit Thrush", 8),
            ("Cardinalis cardinalis", "Northern Cardinal", 7),
            ("Poecile carolinensis", "Carolina Chickadee", 6),
            ("Cyanocitta cristata", "Blue Jay", 5),
            ("Sitta carolinensis", "White-breasted Nuthatch", 4),
            ("Junco hyemalis", "Dark-eyed Junco", 2),
            ("Corvus brachyrhynchos", "American Crow", 2),
        ]
        let ranked = names.enumerated().map { index, name in
            DetectionQuery.SpeciesCount(scientificName: name.0, commonName: name.1, count: name.2,
                                        lastHeard: now.addingTimeInterval(-Double(index) * 60))
        }
        let snapshot = WidgetSnapshot(server: "", asOf: now, windowMinutes: 15, ranked: ranked, fallback: nil)
        return TopBirdEntry(date: now, snapshot: snapshot, image: nil, isStale: false,
                            host: "birdnet.example.com", windowMinutes: 15)
    }

    static var quietSample: TopBirdEntry {
        let now = Date()
        let fallback = DetectionQuery.SpeciesCount(scientificName: "Cardinalis cardinalis",
                                                   commonName: "Northern Cardinal", count: 1,
                                                   lastHeard: now.addingTimeInterval(-3600))
        let snapshot = WidgetSnapshot(server: "", asOf: now, windowMinutes: 15, ranked: [], fallback: fallback)
        return TopBirdEntry(date: now, snapshot: snapshot, image: nil, isStale: false,
                            host: "birdnet.example.com", windowMinutes: 15)
    }
}
