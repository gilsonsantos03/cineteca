import Foundation

actor MovieReleasesCache {
    struct Key: Hashable {
        let language: AppLanguage
        let region: String
        let from: Date
        let to: Date
    }

    private struct Entry {
        let movies: [Movie]
        let storedAt: Date
    }

    private static let lifetime: TimeInterval = 6 * 60 * 60

    private var entries: [Key: Entry] = [:]

    func movies(for key: Key) -> [Movie]? {
        guard let entry = entries[key], Date().timeIntervalSince(entry.storedAt) < Self.lifetime else {
            return nil
        }
        return entry.movies
    }

    func store(_ movies: [Movie], for key: Key) {
        entries[key] = Entry(movies: movies, storedAt: Date())
    }
}
