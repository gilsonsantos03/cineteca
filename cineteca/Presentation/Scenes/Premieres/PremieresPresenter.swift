import Foundation

protocol PremieresPresentationLogic {
    func presentSelectInitialTab(response: PremieresModels.SelectInitialTab.Response)
    func presentCalendarLoading()
    func presentFetchCalendar(response: PremieresModels.FetchCalendar.Response)
    func presentFetchPremieres(response: PremieresModels.FetchPremieres.Response)
}

final class PremieresPresenter {
    weak var view: PremieresDisplayLogic?

    private let calendar = Calendar(identifier: .gregorian)
    private let releaseDateFormatter = ReleaseDateFormatter(monthStyle: .full)
    private let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = LanguageManager.locale
        formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return formatter
    }()
}

extension PremieresPresenter: PremieresPresentationLogic {
    func presentSelectInitialTab(response: PremieresModels.SelectInitialTab.Response) {
        view?.displaySelectInitialTab(
            viewModel: .init(tab: response.hasUnreadNotices ? .watchlist : .calendar)
        )
    }

    func presentCalendarLoading() {
        view?.displayCalendarLoading()
    }

    func presentFetchCalendar(response: PremieresModels.FetchCalendar.Response) {
        switch response {
        case let .content(movies, watchlistMovieIDs):
            view?.displayFetchCalendar(
                viewModel: .content(makeCalendarDays(from: movies, watchlistMovieIDs: watchlistMovieIDs))
            )
        case .error:
            view?.displayFetchCalendar(viewModel: .error)
        }
    }

    func presentFetchPremieres(response: PremieresModels.FetchPremieres.Response) {
        view?.displayFetchPremieres(
            viewModel: .init(
                premieres: response.notices.map(makePremiereViewModel),
                upcomingReleases: response.upcomingReleases.map(makeUpcomingViewModel),
                isActivationVisible: response.preference != .enabled
            )
        )
    }

    private func makeCalendarDays(
        from movies: [Movie],
        watchlistMovieIDs: Set<Int>
    ) -> [PremieresModels.CalendarDayViewModel] {
        let datedMovies = movies.compactMap { movie in
            movie.releaseDate.map { (date: calendar.startOfDay(for: $0), movie: movie) }
        }
        return Dictionary(grouping: datedMovies, by: \.date)
            .sorted { $0.key < $1.key }
            .map { date, entries in
                PremieresModels.CalendarDayViewModel(
                    date: date,
                    title: dayTitle(for: date),
                    hasWatchlistMovie: entries.contains { watchlistMovieIDs.contains($0.movie.id) },
                    premieres: entries.map {
                        makeCalendarPremiere(
                            from: $0.movie,
                            isInWatchlist: watchlistMovieIDs.contains($0.movie.id)
                        )
                    }
                )
            }
    }

    private func makeCalendarPremiere(
        from movie: Movie,
        isInWatchlist: Bool
    ) -> PremieresModels.PremiereViewModel {
        PremieresModels.PremiereViewModel(
            movieId: movie.id,
            title: movie.title,
            message: isInWatchlist
                ? Strings.PremieresScene.Calendar.inWatchlist
                : movie.genres.prefix(2).map(\.name).joined(separator: ", "),
            posterURL: movie.posterURL,
            isUnread: false,
            isInWatchlist: isInWatchlist
        )
    }

    private func dayTitle(for date: Date) -> String {
        let title = dayFormatter.string(from: date)
        return title.prefix(1).uppercased() + title.dropFirst()
    }

    private func makePremiereViewModel(
        from notice: MovieReleaseNotice
    ) -> PremieresModels.PremiereViewModel {
        PremieresModels.PremiereViewModel(
            movieId: notice.release.movieId,
            title: notice.release.title,
            message: message(for: notice.release.releaseDate),
            posterURL: notice.release.posterURL,
            isUnread: !notice.isRead,
            isInWatchlist: false
        )
    }

    private func makeUpcomingViewModel(
        from release: MovieRelease
    ) -> PremieresModels.PremiereViewModel {
        PremieresModels.PremiereViewModel(
            movieId: release.movieId,
            title: release.title,
            message: upcomingMessage(for: release.releaseDate),
            posterURL: release.posterURL,
            isUnread: false,
            isInWatchlist: false
        )
    }

    private func upcomingMessage(for releaseDate: Date) -> String {
        guard !calendar.isDateInTomorrow(releaseDate) else {
            return Strings.PremieresScene.Upcoming.tomorrow
        }
        return String(
            format: Strings.PremieresScene.Upcoming.dateFormat,
            releaseDateFormatter.string(from: releaseDate)
        )
    }

    private func message(for releaseDate: Date) -> String {
        guard !calendar.isDateInToday(releaseDate) else {
            return Strings.PremieresScene.Release.today
        }
        guard !calendar.isDateInYesterday(releaseDate) else {
            return Strings.PremieresScene.Release.yesterday
        }
        return String(
            format: Strings.PremieresScene.Release.dateFormat,
            releaseDateFormatter.string(from: releaseDate)
        )
    }
}
