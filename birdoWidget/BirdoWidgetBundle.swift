//
//  BirdoWidgetBundle.swift
//  birdoWidget
//

import SwiftUI
import WidgetKit

@main
struct BirdoWidgetBundle: WidgetBundle {
    var body: some Widget {
        TopBirdWidget()
        RecentActivityWidget()
    }
}
