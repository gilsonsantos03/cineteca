import UIKit

protocol NotificationSettingsDisplayLogic: AnyObject {
    func displayFetchSettings(viewModel: NotificationSettingsModels.FetchSettings.ViewModel)
}

final class NotificationSettingsViewController: UIViewController {
    private let customView: NotificationSettingsView
    private let interactor: NotificationSettingsBusinessLogic
    private let router: NotificationSettingsRoutingLogic

    init(
        customView: NotificationSettingsView,
        interactor: NotificationSettingsBusinessLogic,
        router: NotificationSettingsRoutingLogic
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
        observeAppActivation()
        fetchSettings()
    }

    private func observeAppActivation() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(fetchSettings),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    @objc private func fetchSettings() {
        interactor.fetchSettings(request: .init())
    }
}

extension NotificationSettingsViewController: NotificationSettingsDisplayLogic {
    func displayFetchSettings(viewModel: NotificationSettingsModels.FetchSettings.ViewModel) {
        customView.showContent(viewModel: viewModel)
    }
}

extension NotificationSettingsViewController: NotificationSettingsViewDelegate {
    func didTapBack() {
        router.routeBack()
    }

    func didChangeRelease(isEnabled: Bool) {
        interactor.updateRelease(request: .init(isEnabled: isEnabled))
    }

    func didTapOpenSettings() {
        router.routeToSystemSettings()
    }
}
