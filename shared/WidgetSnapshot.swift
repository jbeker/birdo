//
//  WidgetSnapshot.swift
//  birdo
//

import Foundation

/// Last successful widget fetch, kept in the app group so the widget can
/// keep showing something when the server is unreachable. Each window length
/// has its own file: a ranking for 10 minutes says nothing about 60.
nonisolated struct WidgetSnapshot: Codable, Equatable {
    var asOf: Date
    var windowMinutes: Int
    var ranked: [DetectionQuery.SpeciesCount]
    /// Most recent species overall, used when `ranked` is empty.
    var fallback: DetectionQuery.SpeciesCount?

    var headline: DetectionQuery.SpeciesCount? { ranked.first ?? fallback }

    static var defaultDirectory: URL {
        AppGroup.containerURL
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }

    private static func fileURL(windowMinutes: Int, in directory: URL) -> URL {
        directory.appendingPathComponent("widget-last-\(windowMinutes).json")
    }

    static func load(windowMinutes: Int, from directory: URL = defaultDirectory) -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: fileURL(windowMinutes: windowMinutes, in: directory)) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save(to directory: URL = defaultDirectory) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: Self.fileURL(windowMinutes: windowMinutes, in: directory), options: .atomic)
    }
}
