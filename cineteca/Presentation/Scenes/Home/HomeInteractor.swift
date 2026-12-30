import Foundation

protocol HomeBusinessLogic {
    func fetchContent(request: HomeModels.FetchContent.Request)
    func refresh()
    func selectGenre(request: HomeModels.SelectGenre.Request)
    func fetchWatchlist(request: HomeModels.FetchWatchlist.Request)
    func watchTrailer(request: HomeModels.WatchTrailer.Request)
    func didTapWatchlist(request: HomeModels.DidTapWatchlist.Request)
    func fetchPremieresStatus(request: HomeModels.FetchPremieresStatus.Request)
}

final class HomeInteractor {
    private let presenter: HomePresentationLogic
    private let repository: MovieRepositoryProtocol
    private let genreRepository: GenreRepositoryProtocol
    private let activityRepository: MovieActivityRepositoryProtocol
    private let notificationRepository: ReleaseNotificationRepositoryProtocol

    private var cachedHomeContent: CachedHomeContent?
    private var sortedGenres: [Genre] = []
    private var selectedGenreIndex = 0

    init(
        presenter: HomePresentationLogic,
        repository: MovieRepositoryProtocol,
        genreRepository: GenreRepositoryProtocol,
        activityRepository: MovieActivityRepositoryProtocol,
        notificationRepository: ReleaseNotificationRepositoryProtocol
    ) {
        self.presenter = presenter
        self.repository = repository
        self.genreRepository = genreRepository
        self.activityRepository = activityRepository
        self.notificationRepository = notificationRepository
    }
}

extension HomeInteractor: HomeBusinessLogic {
    func fetchContent(request: HomeModels.FetchContent.Request) {
        presenter.presentLoading()
        Task { await loadContent() }
    }

    func refresh() {
        Task {
            await genreRepository.invalidateCache()
            await loadContent()
        }
    }

    func selectGenre(request: HomeModels.SelectGenre.Request) {
        guard request.index != selectedGenreIndex else { return }
        guard request.index >= 0, request.index <= sortedGenres.count else { return }
        selectedGenreIndex = request.index
        guard let cachedHomeContent else { return }
        presentFilteredContent(from: cachedHomeContent)
    }

    func fetchWatchlist(request: HomeModels.FetchWatchlist.Request) {
        guard cachedHomeContent != nil else { return }
        if let cachedActivities = activityRepository.cachedActivities() {
            presentWatchlist(from: cachedActivities)
        }

        Task {
            guard let activities = try? await activityRepository.fetchActivities() else { return }
            await MainActor.run {
                presentWatchlist(from: activities)
            }
        }
    }

    func watchTrailer(request: HomeModels.WatchTrailer.Request) {
        Task {
            let response: HomeModels.WatchTrailer.Response
            do {
                if let youtubeKey = try await repository.fetchTrailerKey(for: request.movieId) {
                    response = .success(youtubeKey: youtubeKey)
                } else {
                    response = .unavailable
                }
            } catch {
                response = .unavailable
            }
            await MainActor.run { presenter.presentWatchTrailer(response: response) }
        }
    }

    func didTapWatchlist(request: HomeModels.DidTapWatchlist.Request) {
        guard let movie = cachedHomeContent?.movie(withID: request.movieId) else {
            presenter.presentDidTapWatchlist(response: .error)
            return
        }

        Task {
            let response: HomeModels.DidTapWatchlist.Response
            do {
                try await activityRepository.upsertMetadata(
                    Self.makeActivityMetadata(from: movie)
                )
                let activity = try await activityRepository.setWatchlist(
                    request.isInWatchlist,
                    for: request.movieId
                )
                response = .success(activity)
            } catch {
                response = .error
            }

            await MainActor.run {
                if case let .success(activity) = response {
                    cachedHomeContent?.watchlistByMovieID[request.movieId] = activity.isInWatchlist
                }
                presenter.presentDidTapWatchlist(response: response)
            }
        }
    }

    func fetchPremieresStatus(request: HomeModels.FetchPremieresStatus.Request) {
        Task {
            let hasUnreadNotices = await notificationRepository.hasUnreadNotices()
            await MainActor.run {
                presenter.presentFetchPremieresStatus(
                    response: .init(hasUnreadNotices: hasUnreadNotices)
                )
            }
        }
    }

    private func loadContent() async {
        do {
            let genres = try await genreRepository.genres()

            async let featured = repository.fetchFeatured(genres: genres)
            async let nowPlaying = repository.fetchNowPlaying(genres: genres)
            async let upcoming = repository.fetchUpcoming(genres: genres)
            async let trending = repository.fetchTrending(genres: genres)
            async let topRated = repository.fetchTopRated(genres: genres)

            let (featuredMovies, nowPlayingMovies, upcomingMovies, trendingMovies, topRatedMovies) = try await (
                featured, nowPlaying, upcoming, trending, topRated
            )

            guard let featuredMovie = featuredMovies.first else {
                await MainActor.run { presenter.presentFetchContent(response: .error) }
                return
            }

            let activities = (try? await activityRepository.fetchActivities()) ?? []
            let content = CachedHomeContent(
                featured: featuredMovie,
                nowPlaying: nowPlayingMovies,
                upcoming: upcomingMovies,
                trending: trendingMovies,
                topRated: topRatedMovies,
                watchlistByMovieID: Self.watchlistByMovieID(from: activities)
            )
            await MainActor.run {
                sortedGenres = genres.sorted { $0.name < $1.name }
                cachedHomeContent = content
                presentFilteredContent(from: content)
            }
        } catch {
            await MainActor.run { presenter.presentFetchContent(response: .error) }
        }
    }

    private func presentFilteredContent(from content: CachedHomeContent) {
        let selectedGenre = selectedGenre
        let featured = resolveFeatured(from: content, genre: selectedGenre)
        presenter.presentFetchContent(
            response: .content(
                featured: featured,
                nowPlaying: filter(content.nowPlaying, by: selectedGenre),
                upcoming: filter(content.upcoming, by: selectedGenre),
                trending: filter(content.trending, by: selectedGenre),
                topRated: filter(content.topRated, by: selectedGenre),
                genreFilter: HomeModels.GenreFilter(genres: sortedGenres, selectedIndex: selectedGenreIndex),
                featuredIsInWatchlist: featured.map {
                    content.watchlistByMovieID[$0.id] ?? false
                } ?? false
            )
        )
    }

    private func presentWatchlist(from activities: [MovieActivity]) {
        guard var content = cachedHomeContent else { return }
        content.watchlistByMovieID = Self.watchlistByMovieID(from: activities)
        cachedHomeContent = content
        let featured = resolveFeatured(from: content, genre: selectedGenre)
        presenter.presentFetchWatchlist(
            response: .init(
                featuredIsInWatchlist: featured.map { content.watchlistByMovieID[$0.id] ?? false } ?? false
            )
        )
    }

    private static func watchlistByMovieID(from activities: [MovieActivity]) -> [Int: Bool] {
        Dictionary(
            uniqueKeysWithValues: activities.map { ($0.metadata.movieId, $0.isInWatchlist) }
        )
    }

    private var selectedGenre: Genre? {
        guard selectedGenreIndex > 0, selectedGenreIndex <= sortedGenres.count else { return nil }
        return sortedGenres[selectedGenreIndex - 1]
    }

    private func filter(_ movies: [Movie], by genre: Genre?) -> [Movie] {
        guard let genre else { return movies }
        return movies.filter { movie in
            movie.genres.contains { $0.id == genre.id }
        }
    }

    private func resolveFeatured(from content: CachedHomeContent, genre: Genre?) -> Movie? {
        guard let genre else { return content.featured }
        guard !content.featured.genres.contains(where: { $0.id == genre.id }) else {
            return content.featured
        }
        return filter(content.nowPlaying, by: genre).first
            ?? filter(content.trending, by: genre).first
            ?? filter(content.topRated, by: genre).first
    }
}

private struct CachedHomeContent {
    let featured: Movie
    let nowPlaying: [Movie]
    let upcoming: [Movie]
    let trending: [Movie]
    let topRated: [Movie]
    var watchlistByMovieID: [Int: Bool]

    func movie(withID movieID: Int) -> Movie? {
        ([featured] + nowPlaying + trending + topRated)
            .first { $0.id == movieID }
    }
}

private extension HomeInteractor {
    static func makeActivityMetadata(from movie: Movie) -> MovieActivityMetadata {
        MovieActivityMetadata(
            movieId: movie.id,
            title: movie.title,
            posterURL: movie.posterURL,
            backdropURL: movie.backdropURL,
            runtimeMinutes: movie.runtime,
            releaseYear: movie.releaseYear,
            genres: movie.genres,
            directorNames: [],
            actorNames: []
        )
    }
}
