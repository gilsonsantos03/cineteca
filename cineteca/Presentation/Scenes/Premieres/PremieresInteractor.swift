import Foundation

protocol PremieresBusinessLogic {
    func selectInitialTab(request: PremieresModels.SelectInitialTab.Request)
    func fetchCalendar(request: PremieresModels.FetchCalendar.Request)
    func fetchPremieres(request: PremieresModels.FetchPremieres.Request)
    func refreshPremieres()
}

final class PremieresInteractor {
    private let presenter: PremieresPresentationLogic
    private let movieRepository: MovieRepositoryProtocol
    private let genreRepository: GenreRepositoryProtocol
    private let activityRepository: MovieActivityRepositoryProtocol
    private let notificationRepository: ReleaseNotificationRepositoryProtocol
    private let calendar = Calendar(identifier: .gregorian)
    private var unreadMovieIDs = Set<Int>()
    private var calendarTask: Task<Void, Never>?
    private var presentedMonth: Date?

    init(
        presenter: PremieresPresentationLogic,
        movieRepository: MovieRepositoryProtocol,
        genreRepository: GenreRepositoryProtocol,
        activityRepository: MovieActivityRepositoryProtocol,
        notificationRepository: ReleaseNotificationRepositoryProtocol
    ) {
        self.presenter = presenter
        self.movieRepository = movieRepository
        self.genreRepository = genreRepository
        self.activityRepository = activityRepository
        self.notificationRepository = notificationRepository
    }
}

extension PremieresInteractor: PremieresBusinessLogic {
    func selectInitialTab(request: PremieresModels.SelectInitialTab.Request) {
        Task {
            let hasUnreadNotices = await notificationRepository.hasUnreadNotices()
            await MainActor.run {
                presenter.presentSelectInitialTab(response: .init(hasUnreadNotices: hasUnreadNotices))
            }
        }
    }

    func fetchCalendar(request: PremieresModels.FetchCalendar.Request) {
        calendarTask?.cancel()
        if presentedMonth != request.month {
            presentedMonth = nil
            presenter.presentCalendarLoading()
        }
        calendarTask = Task {
            let response = await calendarResponse(for: request.month)
            await MainActor.run {
                guard !Task.isCancelled else { return }
                if case .content = response {
                    presentedMonth = request.month
                } else {
                    presentedMonth = nil
                }
                presenter.presentFetchCalendar(response: response)
            }
        }
    }

    func fetchPremieres(request: PremieresModels.FetchPremieres.Request) {
        unreadMovieIDs.removeAll()
        refreshPremieres()
    }

    func refreshPremieres() {
        Task {
            let notices = await notificationRepository.fetchNotices()
            let upcomingReleases = await notificationRepository.fetchUpcomingReleases()
            let preference = await notificationRepository.fetchPreference()
            await MainActor.run {
                unreadMovieIDs.formUnion(notices.filter { !$0.isRead }.map(\.release.movieId))
                presenter.presentFetchPremieres(
                    response: .init(
                        notices: notices.map(keepingUnreadHighlight),
                        upcomingReleases: upcomingReleases,
                        preference: preference
                    )
                )
            }
            await notificationRepository.markAllAsRead()
        }
    }

    private func calendarResponse(for month: Date) async -> PremieresModels.FetchCalendar.Response {
        guard let lastDay = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: month) else {
            return .error
        }
        do {
            let genres = try await genreRepository.genres()
            let movies = try await movieRepository.fetchTheatricalReleases(
                from: month,
                to: lastDay,
                genres: genres
            )
            let activities = (try? await activityRepository.fetchActivities()) ?? []
            return .content(
                movies: movies,
                watchlistMovieIDs: Set(activities.filter(\.isInWatchlist).map(\.metadata.movieId))
            )
        } catch {
            return .error
        }
    }

    private func keepingUnreadHighlight(_ notice: MovieReleaseNotice) -> MovieReleaseNotice {
        MovieReleaseNotice(
            release: notice.release,
            isRead: !unreadMovieIDs.contains(notice.release.movieId)
        )
    }
}
