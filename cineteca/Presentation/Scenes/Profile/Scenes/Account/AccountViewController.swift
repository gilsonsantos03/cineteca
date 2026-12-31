import UIKit

protocol AccountDisplayLogic: AnyObject {
    func displayFetchAccount(viewModel: AccountModels.FetchAccount.ViewModel)
    func displayLoading()
}

final class AccountViewController: UIViewController {
    private let customView: AccountView
    private let interactor: AccountBusinessLogic
    private let userRepository: UserRepositoryProtocol
    private let router: AccountRoutingLogic
    private let authRepository: AuthRepositoryProtocol

    init(
        customView: AccountView,
        interactor: AccountBusinessLogic,
        userRepository: UserRepositoryProtocol,
        router: AccountRoutingLogic,
        authRepository: AuthRepositoryProtocol
    ) {
        self.customView = customView
        self.interactor = interactor
        self.userRepository = userRepository
        self.router = router
        self.authRepository = authRepository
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
        interactor.fetchAccount(request: .init())
    }
}

extension AccountViewController: AccountDisplayLogic {
    func displayLoading() {
        customView.showLoading()
    }

    func displayFetchAccount(viewModel: AccountModels.FetchAccount.ViewModel) {
        switch viewModel {
        case let .content(content):
            customView.showContent(content: content)
        case .error:
            customView.showError()
        }
    }
}

extension AccountViewController: AccountViewDelegate {
    func didTapBack() {
        router.routeBack()
    }

    func didRequestRetry() {
        interactor.fetchAccount(request: .init())
    }

    func didSelectRow(action: AccountModels.RowAction) {
        switch action {
        case .logout:
            confirmLogout()
        case .deleteAccount:
            confirmDeleteAccount()
        }
    }

    private func confirmLogout() {
        let alert = UIAlertController(
            title: Strings.AccountScene.Row.logout,
            message: Strings.AccountScene.logoutConfirmation,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: Strings.Common.cancel, style: .cancel))
        alert.addAction(UIAlertAction(title: Strings.AccountScene.Row.logout, style: .destructive) { [weak self] _ in
            do {
                try self?.authRepository.signOut()
                self?.router.routeBack()
            } catch {
                self?.showError(error)
            }
        })
        present(alert, animated: true)
    }

    private func confirmDeleteAccount() {
        let alert = UIAlertController(
            title: Strings.AccountScene.Row.deleteAccount,
            message: Strings.AccountScene.deleteConfirmation,
            preferredStyle: .alert
        )
        let deleteAction = UIAlertAction(
            title: Strings.AccountScene.Row.deleteAccount,
            style: .destructive
        ) { [weak self, weak alert] _ in
            self?.deleteAccount(password: alert?.textFields?.first?.text ?? "")
        }
        deleteAction.isEnabled = false
        alert.addTextField { [weak deleteAction] textField in
            textField.placeholder = Strings.AuthenticationScene.password
            textField.isSecureTextEntry = true
            textField.textContentType = .password
            textField.addAction(
                UIAction { [weak textField, weak deleteAction] _ in
                    deleteAction?.isEnabled = textField?.text?.isEmpty == false
                },
                for: .editingChanged
            )
        }
        alert.addAction(UIAlertAction(title: Strings.Common.cancel, style: .cancel))
        alert.addAction(deleteAction)
        present(alert, animated: true)
    }

    private func deleteAccount(password: String) {
        setDeleting(true)
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                try await authRepository.reauthenticate(password: password)
                try await userRepository.deleteCurrentUserData()
                try await authRepository.deleteAccount()
                setDeleting(false)
                router.routeBack()
            } catch AuthenticationError.invalidCredential, AuthenticationError.invalidCredentials {
                setDeleting(false)
                showAlert(message: Strings.AccountScene.wrongPassword)
            } catch {
                setDeleting(false)
                showError(error)
            }
        }
    }

    private func setDeleting(_ isDeleting: Bool) {
        customView.setDeleting(isDeleting)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = !isDeleting
    }

    private func showError(_ error: Error) {
        showAlert(message: (error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
    }

    private func showAlert(message: String) {
        let alert = UIAlertController(
            title: Strings.Common.error,
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: Strings.Common.ok, style: .default))
        present(alert, animated: true)
    }
}
