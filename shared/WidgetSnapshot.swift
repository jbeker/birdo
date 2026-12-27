//
//  WidgetSnapshot.swift
//  birdo
//

import Foundation

/// Last successful widget fetch, kept in the app group so the widget can
/// keep showing something when the server is unreachable. Each window length
/// has its own file: a ranking for 10 minutes says nothing about 60. A result
/// also names its server, so that it is not passed off as another server's.
nonisolated struct WidgetSnapshot: Codable, Equatable {
    /// Address of the server the result came from.
    var server: String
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

    /// The saved result, unless it came from a server other than `server`.
    static func load(windowMinutes: Int, server: String, from directory: URL = defaultDirectory) -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: fileURL(windowMinutes: windowMinutes, in: directory)),
              let saved = try? JSONDecoder().decode(WidgetSnapshot.self, from: data),
              saved.server == server
        else { return nil }
        return saved
    }

    func save(to directory: URL = defaultDirectory) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: Self.fileURL(windowMinutes: windowMinutes, in: directory), options: .atomic)
    }
}
