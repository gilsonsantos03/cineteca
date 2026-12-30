import Foundation

struct MovieRelease: Codable, Sendable, Equatable {
    let movieId: Int
    let title: String
    let posterURL: URL?
    let releaseDate: Date
}

struct MovieReleaseNotice: Sendable, Equatable {
    let release: MovieRelease
    let isRead: Bool
}
