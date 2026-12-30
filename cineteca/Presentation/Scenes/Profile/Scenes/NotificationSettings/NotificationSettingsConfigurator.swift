import UIKit

@MainActor
final class NotificationSettingsConfigurator {
    static func resolve(
        notificationRepository: ReleaseNotificationRepositoryProtocol
    ) -> UIViewController {
        let presenter = NotificationSettingsPresenter()
        let interactor = NotificationSettingsInteractor(
            presenter: presenter,
            notificationRepository: notificationRepository
        )
        let router = NotificationSettingsRouter()
        let viewController = NotificationSettingsViewController(
            customView: NotificationSettingsView(),
            interactor: interactor,
            router: router
        )

        presenter.view = viewController
        router.viewController = viewController

        return viewController
    }
}
