import UIKit
import Cartography

protocol AccountViewDelegate: AnyObject {
    func didTapBack()
    func didRequestRetry()
    func didSelectRow(action: AccountModels.RowAction)
}

final class AccountView: UIView {

    // MARK: - Properties

    weak var delegate: AccountViewDelegate?

    // MARK: - UI Components

    private lazy var contentView = AccountContentView()
    private lazy var errorView = BackNavigationErrorView()

    private lazy var loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.color = .accentYellow
        indicator.hidesWhenStopped = true
        return indicator
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        backgroundColor = .appBackground
        contentView.delegate = self
        errorView.delegate = self
        errorView.configure(
            viewModel: .init(
                navigationTitle: Strings.AccountScene.title,
                errorTitle: Strings.AccountScene.loadErrorTitle
            )
        )
        errorView.isHidden = true
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(contentView)
        addSubview(loadingIndicator)
        addSubview(errorView)
    }

    private func setupConstraints() {
        constrainContentView()
        constrainLoadingIndicator()
        constrainErrorView()
    }

    private func constrainContentView() {
        constrain(contentView, self) { view, superview in
            view.edges == superview.edges
        }
    }

    private func constrainLoadingIndicator() {
        constrain(loadingIndicator, self) { indicator, superview in
            indicator.centerX == superview.centerX
            indicator.centerY == superview.centerY
        }
    }

    private func constrainErrorView() {
        constrain(errorView, self) { error, superview in
            error.edges == superview.edges
        }
    }

    // MARK: - Public API

    func showLoading() {
        contentView.isHidden = true
        errorView.isHidden = true
        loadingIndicator.startAnimating()
    }

    func showContent(content: AccountModels.FetchAccount.ViewModel.Content) {
        loadingIndicator.stopAnimating()
        errorView.isHidden = true
        contentView.configure(content: content)
        contentView.isHidden = false
    }

    func showError() {
        loadingIndicator.stopAnimating()
        contentView.isHidden = true
        errorView.isHidden = false
    }

    func setDeleting(_ isDeleting: Bool) {
        contentView.isHidden = isDeleting
        guard isDeleting else {
            loadingIndicator.stopAnimating()
            return
        }
        loadingIndicator.startAnimating()
    }
}

// MARK: - BackNavigationErrorViewDelegate

extension AccountView: BackNavigationErrorViewDelegate {
    func didRequestRetry() {
        delegate?.didRequestRetry()
    }
}

// MARK: - AccountContentViewDelegate

extension AccountView: AccountContentViewDelegate {
    func didTapBack() {
        delegate?.didTapBack()
    }

    func didSelectRow(action: AccountModels.RowAction) {
        delegate?.didSelectRow(action: action)
    }
}
