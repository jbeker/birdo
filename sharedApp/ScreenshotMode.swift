//
//  ScreenshotMode.swift
//  birdo
//
//  Fixed sample data for App Store screenshots and the onboarding demo.
//  Screenshots: the UI test that fastlane snapshot runs launches the app with
//  `-ScreenshotMode`, plus `-ScreenshotTab today` to open on the Today tab.
//  Demo: "Try a demo" during onboarding sets AppGroup.demoModeKey.
//
//  Either way the lists come from here instead of a server, and the photos
//  are bundled with the iOS app (birdoiOS/DemoPhotos). They are public
//  domain (CC0) images by Adam Jackson, from Avicommons.
//

import Foundation

enum ScreenshotMode {
    /// Sample data replaces the server, either for screenshots or because
    /// the user chose "Try a demo" during onboarding.
    static var isEnabled: Bool {
        isScreenshotRun || AppGroup.defaults.bool(forKey: AppGroup.demoModeKey)
    }

    /// Launched by the screenshot UI test.
    static let isScreenshotRun = ProcessInfo.processInfo.arguments.contains("-ScreenshotMode")

    /// Credit line for the bundled photos.
    static let photoCredit = "Adam Jackson (CC0) via Avicommons"

    #if !os(watchOS)
    /// Tab to open at launch; `-ScreenshotTab today` selects Today so each
    /// tab can be captured without the UI test tapping anything.
    static var initialTab: AppTab {
        guard isScreenshotRun, UserDefaults.standard.string(forKey: "ScreenshotTab") == "today" else {
            return .nowHearing
        }
        return .today
    }
    #endif

    private struct Species {
        let common: String
        let scientific: String
        let code: String  // eBird code; also names the bundled photo
    }

    private static let species: [Species] = [
        Species(common: "Northern Cardinal", scientific: "Cardinalis cardinalis", code: "norcar"),
        Species(common: "Carolina Wren", scientific: "Thryothorus ludovicianus", code: "carwre"),
        Species(common: "White-breasted Nuthatch", scientific: "Sitta carolinensis", code: "whbnut"),
        Species(common: "Eastern Bluebird", scientific: "Sialia sialis", code: "easblu"),
        Species(common: "American Goldfinch", scientific: "Spinus tristis", code: "amegfi"),
        Species(common: "Dark-eyed Junco", scientific: "Junco hyemalis", code: "daejun"),
        Species(common: "Song Sparrow", scientific: "Melospiza melodia", code: "sonspa"),
        Species(common: "Mourning Dove", scientific: "Zenaida macroura", code: "moudov"),
        Species(common: "Northern Flicker", scientific: "Colaptes auratus", code: "norfli"),
        Species(common: "White-throated Sparrow", scientific: "Zonotrichia albicollis", code: "whtspa"),
        Species(common: "Red-winged Blackbird", scientific: "Agelaius phoeniceus", code: "rewbla"),
        Species(common: "American Crow", scientific: "Corvus brachyrhynchos", code: "amecro"),
    ]

    static var speciesCodes: [String: String] {
        Dictionary(uniqueKeysWithValues: species.map { ($0.scientific, $0.code) })
    }

    /// Bundled photo for a sample species, or nil outside the iOS app.
    static func photoURL(for scientificName: String) -> URL? {
        guard let code = species.first(where: { $0.scientific == scientificName })?.code else { return nil }
        return Bundle.main.url(forResource: "demo-\(code)", withExtension: "jpg")
    }

    /// Birds "being heard right now", newest first.
    static func pendingBirds(now: Date = Date()) -> [PendingBird] {
        let live: [(Species, String, Double)] = [
            (species[0], "Back Deck", 0.94),
            (species[1], "Back Deck", 0.89),
            (species[2], "Front Yard", 0.82),
            (species[3], "Front Yard", 0.77),
        ]
        return live.enumerated().map { index, entry in
            let (bird, source, confidence) = entry
            return PendingBird(
                species: bird.common,
                scientificName: bird.scientific,
                thumbnail: "",  // photos come from photoURL(for:)
                status: "active",
                firstDetected: now.timeIntervalSince1970 - Double(index * 20),
                source: source,
                sourceID: source,
                modelContributions: [.init(modelID: "BirdNET", maxConfidence: confidence)]
            )
        }
    }

    /// Today's tally, most detections first. Last-heard times fall before
    /// the 9:41 status bar the screenshots use. A watch simulator's clock
    /// cannot be set, so there they fall before the current time instead.
    static var dailySummary: [DailySpeciesSummary] {
        let counts = [212, 168, 131, 97, 84, 66, 51, 38, 27, 19, 12, 7]
        let lastHeard = ["09:40:12", "09:39:55", "09:38:41", "09:37:03", "09:31:47", "09:26:30",
                         "09:18:09", "09:02:44", "08:51:16", "08:12:58", "07:45:21", "07:03:37"]
        #if os(watchOS)
        let shownTimes = lastHeard.map { shifted($0, to: Date()) }
        #else
        let shownTimes = lastHeard
        #endif
        return species.indices.map { index in
            DailySpeciesSummary(
                scientificName: species[index].scientific,
                commonName: species[index].common,
                speciesCode: species[index].code,
                count: counts[index],
                maxConfidence: 0.95,
                latestHeard: shownTimes[index],
                thumbnailURL: nil  // photos come from photoURL(for:)
            )
        }
    }

    #if os(watchOS)
    /// Moves a sample time from before 9:41 to as long before `now`. Soon
    /// after midnight the gaps shrink, so that every time stays in today.
    private static func shifted(_ clock: String, to now: Date) -> String {
        let parts = clock.split(separator: ":").compactMap { Int($0) }
        let gap = (9 * 60 + 41) * 60 - (parts[0] * 3600 + parts[1] * 60 + parts[2])
        let time = Calendar.current.dateComponents([.hour, .minute, .second], from: now)
        let elapsed = (time.hour ?? 0) * 3600 + (time.minute ?? 0) * 60 + (time.second ?? 0)
        let longestGap = 3 * 3600
        let seconds = elapsed - gap * min(elapsed, longestGap) / longestGap
        return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }
    #endif
}
