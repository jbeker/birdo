//
//  ScreenshotTests.swift
//  birdoiOSUITests
//
//  Captures the App Store screenshots. Run through fastlane
//  (`bundle exec fastlane screenshots`), which supplies `-ScreenshotMode`
//  through the Snapfile.
//
//  The test never queries or taps UI elements: element queries time out on
//  the iPhone Duo simulator. Each screen gets its own launch instead, with
//  `-ScreenshotTab` choosing the tab.
//

import UIKit
import XCTest

final class ScreenshotTests: XCTestCase {
    /// Sample data appears at launch; species photos load from the server.
    private let settleTime: TimeInterval = 8

    @MainActor
    func testScreenshots() {
        // iPad shows both lists side by side, so one screenshot covers it.
        if UIDevice.current.userInterfaceIdiom == .pad {
            capture("01-Overview")
            return
        }
        capture("01-NowHearing")
        capture("02-Today", launchArguments: ["-ScreenshotTab", "today"])
    }

    @MainActor
    private func capture(_ name: String, launchArguments: [String] = []) {
        let app = XCUIApplication()
        setupSnapshot(app)
        app.launchArguments += launchArguments
        app.launch()
        Thread.sleep(forTimeInterval: settleTime)
        snapshot(name, timeWaitingForIdle: 0)
        app.terminate()
    }
}
