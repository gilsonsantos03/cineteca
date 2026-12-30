import UIKit

@MainActor
protocol PremieresRoutingLogic {
    func routeBack()
    func routeToMovieDetails(movieId: Int)
    func routeToNotificationSettings()
}

@MainActor
final class PremieresRouter {
    weak var viewController: UIViewController?
    private let movieDetailsBuilder: MovieDetailsBuilding
    private let notificationSettingsBuilder: NotificationSettingsBuilding

    init(
        movieDetailsBuilder: MovieDetailsBuilding,
        notificationSettingsBuilder: NotificationSettingsBuilding
    ) {
        self.movieDetailsBuilder = movieDetailsBuilder
        self.notificationSettingsBuilder = notificationSettingsBuilder
    }
}

extension PremieresRouter: PremieresRoutingLogic {
    func routeBack() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func routeToMovieDetails(movieId: Int) {
        let movieDetailsViewController = movieDetailsBuilder.makeMovieDetails(movieId: movieId)
        viewController?.navigationController?.pushViewController(movieDetailsViewController, animated: true)
    }

    func routeToNotificationSettings() {
        let settingsViewController = notificationSettingsBuilder.makeNotificationSettings()
        viewController?.navigationController?.pushViewController(settingsViewController, animated: true)
    }
}
