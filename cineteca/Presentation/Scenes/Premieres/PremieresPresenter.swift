import Foundation

protocol PremieresPresentationLogic {
    func presentFetchPremieres(response: PremieresModels.FetchPremieres.Response)
}

final class PremieresPresenter {
    weak var view: PremieresDisplayLogic?

    private let calendar = Calendar(identifier: .gregorian)
    private let releaseDateFormatter = ReleaseDateFormatter(monthStyle: .full)
}

extension PremieresPresenter: PremieresPresentationLogic {
    func presentFetchPremieres(response: PremieresModels.FetchPremieres.Response) {
        view?.displayFetchPremieres(
            viewModel: .init(
                premieres: response.notices.map(makePremiereViewModel),
                upcomingReleases: response.upcomingReleases.map(makeUpcomingViewModel),
                isActivationVisible: response.preference != .enabled
            )
        )
    }

    private func makePremiereViewModel(
        from notice: MovieReleaseNotice
    ) -> PremieresModels.PremiereViewModel {
        PremieresModels.PremiereViewModel(
            movieId: notice.release.movieId,
            title: notice.release.title,
            message: message(for: notice.release.releaseDate),
            posterURL: notice.release.posterURL,
            isUnread: !notice.isRead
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
            isUnread: false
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
