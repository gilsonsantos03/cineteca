import Foundation

protocol HomePresentationLogic {
    func presentFetchContent(response: HomeModels.FetchContent.Response)
    func presentLoading()
    func presentWatchTrailer(response: HomeModels.WatchTrailer.Response)
    func presentFetchWatchlist(response: HomeModels.FetchWatchlist.Response)
    func presentDidTapWatchlist(response: HomeModels.DidTapWatchlist.Response)
    func presentFetchPremieresStatus(response: HomeModels.FetchPremieresStatus.Response)
}

final class HomePresenter {
    weak var view: HomeDisplayLogic?

    private let releaseDateFormatter = ReleaseDateFormatter()
}

extension HomePresenter: HomePresentationLogic {
    func presentFetchContent(response: HomeModels.FetchContent.Response) {
        switch response {
        case let .content(featured, nowPlaying, upcoming, trending, topRated, genreFilter, featuredIsInWatchlist):
            view?.displayFetchContent(
                viewModel: .content(
                    HomeModels.FetchContent.ViewModel.Content(
                        featured: featured.map {
                            makeFeaturedViewModel(
                                from: $0,
                                isInWatchlist: featuredIsInWatchlist
                            )
                        },
                        genreFilter: HomeModels.GenreFilterViewModel(
                            options: [Strings.HomeScene.GenreFilter.all] + genreFilter.genres.map(\.name),
                            selectedIndex: genreFilter.selectedIndex
                        ),
                        nowPlaying: nowPlaying.map { makeCardViewModel(from: $0) },
                        upcoming: upcoming.map(makeUpcomingCardViewModel),
                        trending: trending.map { makeCardViewModel(from: $0, isTrending: true) },
                        topRated: topRated.map { makeCardViewModel(from: $0) }
                    )
                )
            )
        case .error:
            view?.displayFetchContent(viewModel: .error)
        }
    }

    func presentLoading() {
        view?.displayLoading()
    }

    func presentWatchTrailer(response: HomeModels.WatchTrailer.Response) {
        switch response {
        case let .success(youtubeKey):
            view?.displayWatchTrailer(viewModel: .success(youtubeKey: youtubeKey))
        case .unavailable:
            view?.displayWatchTrailer(
                viewModel: .unavailable(
                    title: Strings.HomeScene.TrailerUnavailable.title,
                    message: Strings.HomeScene.TrailerUnavailable.message
                )
            )
        }
    }

    func presentFetchWatchlist(response: HomeModels.FetchWatchlist.Response) {
        view?.displayFetchWatchlist(viewModel: .init(isInWatchlist: response.featuredIsInWatchlist))
    }

    func presentFetchPremieresStatus(response: HomeModels.FetchPremieresStatus.Response) {
        view?.displayFetchPremieresStatus(
            viewModel: .init(isIndicatorVisible: response.hasUnreadNotices)
        )
    }

    func presentDidTapWatchlist(response: HomeModels.DidTapWatchlist.Response) {
        switch response {
        case let .success(activity):
            view?.displayDidTapWatchlist(
                viewModel: .success(isInWatchlist: activity.isInWatchlist)
            )
        case .error:
            view?.displayDidTapWatchlist(viewModel: .error)
        }
    }

    private func makeFeaturedViewModel(
        from movie: Movie,
        isInWatchlist: Bool
    ) -> HomeModels.FeaturedViewModel {
        HomeModels.FeaturedViewModel(
            movieId: movie.id,
            title: movie.title,
            year: movie.releaseYear,
            rating: formatRating(movie.rating),
            genres: Array(movie.genres.prefix(3)).map(\.name),
            backdropURL: movie.backdropURL,
            isInWatchlist: isInWatchlist
        )
    }

    private func makeUpcomingCardViewModel(from movie: Movie) -> HomeModels.MovieCardViewModel {
        makeCardViewModel(
            from: movie,
            releaseDate: movie.releaseDate.map(releaseDateFormatter.string)
        )
    }

    private func makeCardViewModel(
        from movie: Movie,
        isTrending: Bool = false,
        releaseDate: String? = nil
    ) -> HomeModels.MovieCardViewModel {
        HomeModels.MovieCardViewModel(
            id: movie.id,
            title: movie.title,
            rating: formatRating(movie.rating),
            posterURL: movie.posterURL,
            isTrending: isTrending,
            releaseDate: releaseDate
        )
    }

    private func formatRating(_ rating: Double) -> String {
        String(format: "%.1f", rating)
    }
}
