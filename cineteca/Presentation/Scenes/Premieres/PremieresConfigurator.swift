import UIKit

@MainActor
final class PremieresConfigurator {
    static func resolve(
        notificationRepository: ReleaseNotificationRepositoryProtocol,
        movieDetailsBuilder: MovieDetailsBuilding,
        notificationSettingsBuilder: NotificationSettingsBuilding
    ) -> UIViewController {
        let presenter = PremieresPresenter()
        let interactor = PremieresInteractor(
            presenter: presenter,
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
