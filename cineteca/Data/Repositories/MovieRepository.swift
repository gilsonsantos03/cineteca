import Foundation

final class MovieRepository: MovieRepositoryProtocol {
    private static let maximumReleasePages = 5

    private let networkService: NetworkServiceProtocol
    private let languageRepository: LanguageRepositoryProtocol
    private let releasesCache = MovieReleasesCache()

    init(networkService: NetworkServiceProtocol, languageRepository: LanguageRepositoryProtocol) {
        self.networkService = networkService
        self.languageRepository = languageRepository
    }

    func fetchNowPlaying(genres: [Genre]) async throws -> [Movie] {
        try await fetchMovies(from: .nowPlaying(page: 1), genres: genres)
    }

    func fetchUpcoming(genres: [Genre]) async throws -> [Movie] {
        try await fetchMovies(from: .upcoming(page: 1, region: regionCode, today: Date()), genres: genres)
    }

    func fetchTheatricalReleases(from: Date, to: Date, genres: [Genre]) async throws -> [Movie] {
        let key = MovieReleasesCache.Key(
            language: languageRepository.fetchSelectedLanguage(),
            region: regionCode,
            from: from,
            to: to
        )
        if let movies = await releasesCache.movies(for: key) {
            return movies
        }

        let movies = try await fetchReleasePages(from: from, to: to, region: key.region, genres: genres)
        await releasesCache.store(movies, for: key)
        return movies
    }

    func fetchTrending(genres: [Genre]) async throws -> [Movie] {
        try await fetchMovies(from: .trending(page: 1), genres: genres)
    }

    func fetchTopRated(genres: [Genre]) async throws -> [Movie] {
        try await fetchMovies(from: .topRated(page: 1), genres: genres)
    }

    func fetchFeatured(genres: [Genre]) async throws -> [Movie] {
        try await fetchMovies(from: .featured(page: 1), genres: genres)
    }

    func fetchMovieCollection(
        category: MovieCollectionCategory,
        page: Int,
        genres: [Genre]
    ) async throws -> MovieCollectionPage {
        let endpoint: MovieEndpoint

        switch category {
        case .nowPlaying:
            endpoint = .nowPlaying(page: page)
        case .upcoming:
            endpoint = .upcoming(page: page, region: regionCode, today: Date())
        case .trending:
            endpoint = .trending(page: page)
        case .topRated:
            endpoint = .topRated(page: page)
        }

        return try await fetchMoviePage(from: endpoint, page: page, genres: genres)
    }

    func searchMovies(query: String, genres: [Genre]) async throws -> [Movie] {
        try await fetchMovies(from: .search(query: query), genres: genres)
    }

    func discoverMovies(filters: SearchFilters, query: String?, genres: [Genre]) async throws -> [Movie] {
        try await fetchMovies(from: .discover(filters: filters, query: query), genres: genres)
    }

    func fetchMovieDetails(for movieId: Int) async throws -> MovieDetails {
        async let creditsTask: CreditsResponse? = try? networkService.request(
            MovieEndpoint.credits(movieId: movieId)
        )
        async let providersTask: WatchProvidersResponse? = try? networkService.request(
            MovieEndpoint.watchProviders(movieId: movieId)
        )
        async let releaseDatesTask: ReleaseDatesResponse? = try? networkService.request(
            MovieEndpoint.releaseDates(movieId: movieId)
        )
        async let similarTask: MovieListResponse? = try? networkService.request(
            MovieEndpoint.similar(movieId: movieId)
        )

        let detailsResponse: MovieDetailsResponse = try await networkService.request(
            MovieEndpoint.details(movieId: movieId)
        )
        let (credits, providers, releaseDates, similar) = await (
            creditsTask,
            providersTask,
            releaseDatesTask,
            similarTask
        )

        return detailsResponse.toDomain(
            certification: certification(from: releaseDates, for: regionCode),
            cast: (credits?.cast ?? []).sorted { $0.order < $1.order }.prefix(10).map { $0.toDomain() },
            crew: (credits?.crew ?? [])
                .filter { $0.job == "Director" || $0.job == "Writer" || $0.job == "Screenplay" }
                .map { $0.toDomain() },
            watchProviders: providers?.results[regionCode]?.toDomain()
                ?? MovieWatchProviders(groups: [], optionsURL: nil),
            similarMovies: (similar?.results ?? []).map { $0.toDomain(genreLookup: [:]) }
        )
    }

    func fetchReleaseDate(for movieId: Int) async throws -> Date? {
        let response: ReleaseDatesResponse = try await networkService.request(
            MovieEndpoint.releaseDates(movieId: movieId)
        )
        let regionalRelease = response.results.first { $0.iso31661 == regionCode }
        if let releaseDate = regionalRelease?.publicReleaseDate {
            return releaseDate
        }

        let details: MovieDetailsResponse = try await networkService.request(
            MovieEndpoint.details(movieId: movieId)
        )
        return details.releaseDate.flatMap(TMDBDate.day)
    }

    func fetchTrailerKey(for movieId: Int) async throws -> String? {
        let response: VideoListResponse = try await networkService.request(
            MovieEndpoint.videos(movieId: movieId)
        )
        return response.youtubeTrailerKey()
    }

    private func fetchReleasePages(
        from: Date,
        to: Date,
        region: String,
        genres: [Genre]
    ) async throws -> [Movie] {
        let firstPage = try await fetchMoviePage(
            from: .releases(page: 1, region: region, from: from, to: to),
            page: 1,
            genres: genres
        )
        let lastPage = min(firstPage.totalPages, Self.maximumReleasePages)
        guard lastPage > 1 else { return moviesReleased(from: from, to: to, in: [firstPage]) }

        let otherPages = try await withThrowingTaskGroup(of: MovieCollectionPage.self) { group in
            for page in 2...lastPage {
                group.addTask {
                    try await self.fetchMoviePage(
                        from: .releases(page: page, region: region, from: from, to: to),
                        page: page,
                        genres: genres
                    )
                }
            }
            return try await group.reduce(into: []) { $0.append($1) }
        }
        return moviesReleased(
            from: from,
            to: to,
            in: [firstPage] + otherPages.sorted { $0.page < $1.page }
        )
    }

    private func moviesReleased(from: Date, to: Date, in pages: [MovieCollectionPage]) -> [Movie] {
        var movieIDs = Set<Int>()
        return pages.flatMap(\.movies).filter { movie in
            guard let releaseDate = movie.releaseDate, (from...to).contains(releaseDate) else { return false }
            return movieIDs.insert(movie.id).inserted
        }
    }

    private func fetchMovies(from endpoint: MovieEndpoint, genres: [Genre]) async throws -> [Movie] {
        try await fetchMoviePage(from: endpoint, page: 1, genres: genres).movies
    }

    private func fetchMoviePage(
        from endpoint: MovieEndpoint,
        page: Int,
        genres: [Genre]
    ) async throws -> MovieCollectionPage {
        let genreLookup = genres.lookupById
        let response: MovieListResponse = try await networkService.request(endpoint)
        return MovieCollectionPage(
            movies: response.results.map { $0.toDomain(genreLookup: genreLookup) },
            page: response.page ?? page,
            totalPages: response.totalPages ?? page
        )
    }

    private var regionCode: String {
        Locale.current.region?.identifier ?? "US"
    }

    private func certification(
        from response: ReleaseDatesResponse?,
        for regionCode: String
    ) -> String? {
        let matchingCountry = response?.results.first { $0.iso31661 == regionCode }
            ?? response?.results.first { $0.iso31661 == "US" }
        return matchingCountry?.releaseDates.first { !$0.certification.isEmpty }?.certification
    }
}
