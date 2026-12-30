import UIKit

protocol HomeDisplayLogic: AnyObject {
    func displayFetchContent(viewModel: HomeModels.FetchContent.ViewModel)
    func displayLoading()
    func displayWatchTrailer(viewModel: HomeModels.WatchTrailer.ViewModel)
    func displayFetchWatchlist(viewModel: HomeModels.FetchWatchlist.ViewModel)
    func displayDidTapWatchlist(viewModel: HomeModels.DidTapWatchlist.ViewModel)
    func displayFetchPremieresStatus(viewModel: HomeModels.FetchPremieresStatus.ViewModel)
}

final class HomeViewController: UIViewController {
    private let customView: HomeView
    private let interactor: HomeBusinessLogic
    private let router: HomeRoutingLogic
    private let authGate: AuthenticationGateProtocol

    init(
        customView: HomeView,
        interactor: HomeBusinessLogic,
        router: HomeRoutingLogic,
        authGate: AuthenticationGateProtocol
    ) {
        self.customView = customView
        self.interactor = interactor
        self.router = router
        self.authGate = authGate
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() {
        view = customView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
        customView.delegate = self
        observeReleaseNotices()
        interactor.fetchContent(request: .init())
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        interactor.fetchWatchlist(request: .init())
        fetchPremieresStatus()
    }

    private func observeReleaseNotices() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(fetchPremieresStatus),
            name: .releaseNoticesDidChange,
            object: nil
        )
    }

    @objc private func fetchPremieresStatus() {
        interactor.fetchPremieresStatus(request: .init())
    }
}

extension HomeViewController: HomeDisplayLogic {
    func displayFetchContent(viewModel: HomeModels.FetchContent.ViewModel) {
        switch viewModel {
        case let .content(content):
            customView.showContent(content: content)
        case .error:
            customView.showError()
        }
        customView.endRefreshing()
    }

    func displayLoading() {
        customView.showLoading()
    }

    func displayWatchTrailer(viewModel: HomeModels.WatchTrailer.ViewModel) {
        switch viewModel {
        case let .success(youtubeKey):
            router.routeToTrailer(youtubeKey: youtubeKey)
        case let .unavailable(title, message):
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: Strings.HomeScene.TrailerUnavailable.okButton, style: .default))
            present(alert, animated: true)
        }
    }

    func displayFetchWatchlist(viewModel: HomeModels.FetchWatchlist.ViewModel) {
        customView.updateWatchlist(isInWatchlist: viewModel.isInWatchlist)
    }

    func displayFetchPremieresStatus(viewModel: HomeModels.FetchPremieresStatus.ViewModel) {
        customView.updatePremieresIndicator(isVisible: viewModel.isIndicatorVisible)
    }

    func displayDidTapWatchlist(viewModel: HomeModels.DidTapWatchlist.ViewModel) {
        switch viewModel {
        case let .success(isInWatchlist):
            customView.updateWatchlist(isInWatchlist: isInWatchlist, animated: true)
            HapticFeedback.light.play()
        case .error:
            HapticFeedback.error.play()
            let alert = UIAlertController(
                title: Strings.MovieDetailsScene.ActivityError.title,
                message: Strings.MovieDetailsScene.ActivityError.message,
                preferredStyle: .alert
            )
            alert.addAction(
                UIAlertAction(
                    title: Strings.MovieDetailsScene.ActivityError.okButton,
                    style: .default
                )
            )
            present(alert, animated: true)
        }
    }
}

// MARK: - HomeViewDelegate

extension HomeViewController: HomeViewDelegate {
    func didTapPremieres() {
        authGate.performAuthenticated { [weak self] in
            self?.router.routeToPremieres()
        }
    }

    func didTapMovieRecommendation() {
        authGate.performAuthenticated { [weak self] in
            self?.router.routeToMovieRecommendation()
        }
    }

    func didRequestRefresh() {
        interactor.refresh()
    }

    func didRequestRetry() {
        interactor.fetchContent(request: .init())
    }

    func didSelectGenre(at index: Int) {
        interactor.selectGenre(request: .init(index: index))
    }

    func didRequestWatchTrailer(movieId: Int) {
        interactor.watchTrailer(request: .init(movieId: movieId))
    }

    func didTapWatchlist(movieId: Int, isInWatchlist: Bool) {
        authGate.performAuthenticated { [weak self] in
            self?.interactor.didTapWatchlist(
                request: .init(movieId: movieId, isInWatchlist: isInWatchlist)
            )
        }
    }

    func didSelectMovie(id movieId: Int) {
        router.routeToMovieDetails(movieId: movieId)
    }

    func didTapSeeAll(category: MovieCollectionCategory, title: String) {
        router.routeToMovieCatalog(category: category, title: title)
    }
}
