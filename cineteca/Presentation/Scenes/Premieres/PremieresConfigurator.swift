import UIKit

@MainActor
final class PremieresConfigurator {
    static func resolve(
        movieRepository: MovieRepositoryProtocol,
        genreRepository: GenreRepositoryProtocol,
        activityRepository: MovieActivityRepositoryProtocol,
        notificationRepository: ReleaseNotificationRepositoryProtocol,
        movieDetailsBuilder: MovieDetailsBuilding,
        notificationSettingsBuilder: NotificationSettingsBuilding
    ) -> UIViewController {
        let presenter = PremieresPresenter()
        let interactor = PremieresInteractor(
            presenter: presenter,
            movieRepository: movieRepository,
            genreRepository: genreRepository,
            activityRepository: activityRepository,
            notificationRepository: notificationRepository
        )
        let router = PremieresRouter(
            movieDetailsBuilder: movieDetailsBuilder,
            notificationSettingsBuilder: notificationSettingsBuilder
        )
        let viewController = PremieresViewController(
            customView: PremieresView(),
            interactor: interactor,
            router: router
        )

        presenter.view = viewController
        router.viewController = viewController

        return viewController
    }
}
