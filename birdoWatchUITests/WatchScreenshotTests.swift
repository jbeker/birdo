//
//  WatchScreenshotTests.swift
//  birdoWatchUITests
//
//  Captures the App Store screenshot of the watch app. Run through fastlane
//  (`bundle exec fastlane screenshots`), which supplies `-ScreenshotMode`
//  through the Snapfile. The complication cannot be captured here, because a
//  test cannot set up a watch face; see the `watch_face` lane.
//

import XCTest

final class WatchScreenshotTests: XCTestCase {
    /// Sample data appears at launch.
    private let settleTime: TimeInterval = 8

    @MainActor
    func testScreenshots() {
        let app = XCUIApplication()
        setupSnapshot(app)
        app.launch()
        Thread.sleep(forTimeInterval: settleTime)
        snapshot("01-Today", timeWaitingForIdle: 0)
        app.terminate()
    }
}
