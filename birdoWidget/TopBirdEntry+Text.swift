//
//  TopBirdEntry+Text.swift
//  birdoWidget
//
//  State messages shared by the widget views.
//

import Foundation

extension TopBirdEntry.State {
    var messageTitle: String {
        switch self {
        case .unconfigured: String(localized: "Not set up")
        case .unavailable: String(localized: "Unreachable")
        case .quiet: String(localized: "Quiet")
        case .ranked: ""
        }
    }

    var messageSymbol: String {
        switch self {
        case .unconfigured: "gearshape"
        case .unavailable: "wifi.exclamationmark"
        case .quiet, .ranked: "waveform"
        }
    }

    /// What is wrong and what to do, for the states with nothing to show.
    func problem(host: String) -> String? {
        switch self {
        case .unconfigured:
            #if os(watchOS)
            String(localized: "Open birdo on iPhone and on this watch.")
            #else
            String(localized: "Open birdo to connect to your BirdNET-Go server.")
            #endif
        case .unavailable:
            String(localized: "Couldn't reach \(host).")
        case .quiet, .ranked:
            nil
        }
    }
}

extension TopBirdEntry {
    var messageTitle: String { state.messageTitle }
    var messageSymbol: String { state.messageSymbol }

    /// Explanatory line for states other than a normal ranking.
    var subtitle: String? {
        switch state {
        case .unconfigured, .unavailable:
            state.problem(host: host)
        case .quiet:
            if let headline {
                String(localized: "Quiet for \(windowMinutes) min · last heard \(timeText(headline.lastHeard))")
            } else {
                String(localized: "Nothing heard in the last \(windowMinutes) min")
            }
        case .ranked:
            nil
        }
    }

    var shortSubtitle: String? {
        switch state {
        case .ranked:
            nil
        case .quiet:
            if let headline {
                String(localized: "last \(timeText(headline.lastHeard))")
            } else {
                String(localized: "quiet")
            }
        case .unconfigured, .unavailable:
            messageTitle
        }
    }

    /// "as of" text when showing cached data, nil when fresh.
    var staleText: String? {
        guard isStale, state != .unavailable else { return nil }
        return String(localized: "as of \(timeText(asOf))")
    }

    /// Detections across every species in the window.
    var detectionCount: Int {
        ranked.reduce(0) { $0 + $1.count }
    }

    /// A time as read when this entry is on screen, with the day if it is
    /// not the same one.
    func timeText(_ time: Date) -> String {
        HeardTime.text(time, now: date)
    }
}
