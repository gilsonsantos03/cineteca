import Foundation

protocol MovieRepositoryProtocol {
    func fetchNowPlaying(genres: [Genre]) async throws -> [Movie]
    func fetchUpcoming(genres: [Genre]) async throws -> [Movie]
    func fetchTheatricalReleases(from: Date, to: Date, genres: [Genre]) async throws -> [Movie]
    func fetchTrending(genres: [Genre]) async throws -> [Movie]
    func fetchTopRated(genres: [Genre]) async throws -> [Movie]
    func fetchFeatured(genres: [Genre]) async throws -> [Movie]
    func fetchMovieCollection(
        category: MovieCollectionCategory,
        page: Int,
        genres: [Genre]
    ) async throws -> MovieCollectionPage
    func searchMovies(query: String, genres: [Genre]) async throws -> [Movie]
    func discoverMovies(filters: SearchFilters, query: String?, genres: [Genre]) async throws -> [Movie]
    func fetchMovieDetails(for movieId: Int) async throws -> MovieDetails
    func fetchReleaseDate(for movieId: Int) async throws -> Date?
    func fetchTrailerKey(for movieId: Int) async throws -> String?
}
