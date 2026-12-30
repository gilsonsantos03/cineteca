import UIKit

@MainActor
final class HomeConfigurator {
    static func resolve(
        repository: MovieRepositoryProtocol,
        genreRepository: GenreRepositoryProtocol,
        activityRepository: MovieActivityRepositoryProtocol,
        notificationRepository: ReleaseNotificationRepositoryProtocol,
        movieDetailsBuilder: MovieDetailsBuilding,
        movieCatalogBuilder: MovieCatalogBuilding,
        movieRecommendationBuilder: MovieRecommendationBuilding,
        premieresBuilder: PremieresBuilding,
        authGate: AuthenticationGateProtocol
    ) -> UIViewController {
        let presenter = HomePresenter()
        let interactor = HomeInteractor(
            presenter: presenter,
            repository: repository,
            genreRepository: genreRepository,
            activityRepository: activityRepository,
            notificationRepository: notificationRepository
        )
        let router = HomeRouter(
            movieDetailsBuilder: movieDetailsBuilder,
            movieCatalogBuilder: movieCatalogBuilder,
            movieRecommendationBuilder: movieRecommendationBuilder,
            premieresBuilder: premieresBuilder
        )
        let view = HomeView()
        let viewController = HomeViewController(
            customView: view,
            interactor: interactor,
            router: router,
            authGate: authGate
        )

        presenter.view = viewController
        router.viewController = viewController

        return viewController
    }
}
