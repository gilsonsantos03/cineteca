import UIKit
import Cartography

protocol StatsViewDelegate: AnyObject {
    func didRequestAuthentication()
    func didRequestRetry()
    func didSelectPeriod(at index: Int)
}

final class StatsView: UIView {
    weak var delegate: StatsViewDelegate?

    // MARK: - UI Components

    private lazy var contentView = StatsContentView()
    private lazy var authenticationPromptView = AuthenticationPromptView()
    private lazy var errorStateView = ErrorStateView()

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
        authenticationPromptView.delegate = self
        errorStateView.delegate = self
        errorStateView.configure(
            viewModel: .init(
                title: Strings.StatsScene.loadErrorTitle,
                subtitle: Strings.Common.LoadError.subtitle,
                retryButtonTitle: Strings.Common.LoadError.retryButton
            )
        )
        errorStateView.isHidden = true
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(contentView)
        addSubview(loadingIndicator)
        addSubview(authenticationPromptView)
        addSubview(errorStateView)
    }

    private func setupConstraints() {
        constrainContentView()
        constrainLoadingIndicator()
        constrainAuthenticationPromptView()
        constrainErrorStateView()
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

    private func constrainAuthenticationPromptView() {
        constrain(authenticationPromptView, self) { prompt, superview in
            prompt.centerY == superview.centerY
            prompt.leading == superview.leading + 20
            prompt.trailing == superview.trailing - 20
        }
    }

    private func constrainErrorStateView() {
        constrain(errorStateView, self) { error, superview in
            error.edges == superview.edges
        }
    }

    // MARK: - Public API

    func showLoading() {
        contentView.isHidden = true
        authenticationPromptView.isHidden = true
        errorStateView.isHidden = true
        loadingIndicator.startAnimating()
    }

    func showGuest() {
        contentView.isHidden = true
        errorStateView.isHidden = true
        loadingIndicator.stopAnimating()
        authenticationPromptView.isHidden = false
    }

    func showContent(content: StatsModels.FetchStats.ViewModel.Content) {
        loadingIndicator.stopAnimating()
        authenticationPromptView.isHidden = true
        errorStateView.isHidden = true
        contentView.configure(content: content)
        contentView.isHidden = false
    }

    func showError() {
        loadingIndicator.stopAnimating()
        authenticationPromptView.isHidden = true
        contentView.isHidden = true
        errorStateView.isHidden = false
    }
}

extension StatsView: ErrorStateViewDelegate {
    func didRequestRetry() {
        delegate?.didRequestRetry()
    }
}

extension StatsView: StatsContentViewDelegate {
    func didSelectPeriod(at index: Int) {
        delegate?.didSelectPeriod(at: index)
    }
}

extension StatsView: AuthenticationPromptViewDelegate {
    func didTapAuthenticationPrompt() {
        delegate?.didRequestAuthentication()
    }
}
