import Foundation

protocol PremieresBusinessLogic {
    func fetchPremieres(request: PremieresModels.FetchPremieres.Request)
    func refreshPremieres()
}

final class PremieresInteractor {
    private let presenter: PremieresPresentationLogic
    private let notificationRepository: ReleaseNotificationRepositoryProtocol
    private var unreadMovieIDs = Set<Int>()

    init(
        presenter: PremieresPresentationLogic,
        notificationRepository: ReleaseNotificationRepositoryProtocol
    ) {
        self.presenter = presenter
        self.notificationRepository = notificationRepository
    }
}

extension PremieresInteractor: PremieresBusinessLogic {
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

    private func keepingUnreadHighlight(_ notice: MovieReleaseNotice) -> MovieReleaseNotice {
        MovieReleaseNotice(
            release: notice.release,
            isRead: !unreadMovieIDs.contains(notice.release.movieId)
        )
    }
}
