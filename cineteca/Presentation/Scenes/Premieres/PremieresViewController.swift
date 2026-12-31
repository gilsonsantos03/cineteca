import UIKit

protocol PremieresDisplayLogic: AnyObject {
    func displaySelectInitialTab(viewModel: PremieresModels.SelectInitialTab.ViewModel)
    func displayCalendarLoading()
    func displayFetchCalendar(viewModel: PremieresModels.FetchCalendar.ViewModel)
    func displayFetchPremieres(viewModel: PremieresModels.FetchPremieres.ViewModel)
}

final class PremieresViewController: UIViewController {
    private let customView: PremieresView
    private let interactor: PremieresBusinessLogic
    private let router: PremieresRoutingLogic
    private var selectedTab: PremieresModels.Tab?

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
        interactor.selectInitialTab(request: .init())
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        fetchSelectedTab()
    }

    private func fetchSelectedTab() {
        switch selectedTab {
        case .calendar:
            interactor.fetchCalendar(request: .init(month: customView.visibleMonth))
        case .watchlist:
            interactor.fetchPremieres(request: .init())
        case nil:
            break
        }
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
        guard selectedTab == .watchlist else {
            fetchSelectedTab()
            return
        }
        interactor.refreshPremieres()
    }
}

extension PremieresViewController: PremieresDisplayLogic {
    func displaySelectInitialTab(viewModel: PremieresModels.SelectInitialTab.ViewModel) {
        guard selectedTab == nil else { return }
        customView.selectTab(viewModel.tab)
        didSelectTab(viewModel.tab)
    }

    func displayCalendarLoading() {
        customView.showCalendarLoading()
    }

    func displayFetchCalendar(viewModel: PremieresModels.FetchCalendar.ViewModel) {
        switch viewModel {
        case let .content(days):
            customView.showCalendar(days: days)
        case .error:
            customView.showCalendarError()
        }
    }

    func displayFetchPremieres(viewModel: PremieresModels.FetchPremieres.ViewModel) {
        customView.showContent(viewModel: viewModel)
    }
}

extension PremieresViewController: PremieresViewDelegate {
    func didTapBack() {
        router.routeBack()
    }

    func didSelectTab(_ tab: PremieresModels.Tab) {
        selectedTab = tab
        fetchSelectedTab()
    }

    func didChangeMonth(_ month: Date) {
        interactor.fetchCalendar(request: .init(month: month))
    }

    func didRequestCalendarRetry() {
        interactor.fetchCalendar(request: .init(month: customView.visibleMonth))
    }

    func didTapActivate() {
        router.routeToNotificationSettings()
    }

    func didSelectMovie(id movieId: Int) {
        router.routeToMovieDetails(movieId: movieId)
    }
}
