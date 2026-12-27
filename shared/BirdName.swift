//
//  BirdName.swift
//  birdo
//
//  Shortens common names for places too small to show them whole.
//

import Foundation

nonisolated enum BirdName {
    /// The name with as few leading words dropped as it takes to fit `limit`
    /// characters: "White-throated Sparrow" becomes "Sparrow". The last word
    /// names the kind of bird, so it always stays, even when it is too long.
    static func fitting(_ name: String, limit: Int) -> String {
        var words = name.split(separator: " ")
        while words.count > 1, words.joined(separator: " ").count > limit {
            words.removeFirst()
        }
        return words.joined(separator: " ")
    }
}
