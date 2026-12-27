//
//  BirdoWatchWidgetBundle.swift
//  birdoWatchWidget
//

import SwiftUI
import WidgetKit

@main
struct BirdoWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        WatchTopBirdWidget()
        WatchTodayWidget()
        WatchRecentActivityWidget()
    }
}
