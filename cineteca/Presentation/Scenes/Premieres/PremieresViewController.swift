import UIKit

protocol PremieresDisplayLogic: AnyObject {
    func displayFetchPremieres(viewModel: PremieresModels.FetchPremieres.ViewModel)
}

final class PremieresViewController: UIViewController {
    private let customView: PremieresView
    private let interactor: PremieresBusinessLogic
    private let router: PremieresRoutingLogic

    init(
        customView: PremieresView,
        interactor: PremieresBusinessLogic,
        router: PremieresRoutingLogic
    ) {
        self.customView = customView
        self.interactor = interactor
        self.router = router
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
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        interactor.fetchPremieres(request: .init())
    }

    private func observeReleaseNotices() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(releaseNoticesDidChange),
            name: .releaseNoticesDidChange,
            object: nil
        )
    }

    @objc private func releaseNoticesDidChange() {
        guard viewIfLoaded?.window != nil else { return }
        interactor.refreshPremieres()
    }
}

extension PremieresViewController: PremieresDisplayLogic {
    func displayFetchPremieres(viewModel: PremieresModels.FetchPremieres.ViewModel) {
        customView.showContent(viewModel: viewModel)
    }
}

extension PremieresViewController: PremieresViewDelegate {
    func didTapBack() {
        router.routeBack()
    }

    func didTapActivate() {
        router.routeToNotificationSettings()
    }

    func didSelectMovie(id movieId: Int) {
        router.routeToMovieDetails(movieId: movieId)
    }
}
