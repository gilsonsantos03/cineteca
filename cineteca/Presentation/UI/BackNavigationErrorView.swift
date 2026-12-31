import UIKit
import Cartography

protocol BackNavigationErrorViewDelegate: AnyObject {
    func didTapBack()
    func didRequestRetry()
}

final class BackNavigationErrorView: UIView {

    struct ViewModel {
        let navigationTitle: String
        let errorTitle: String
    }

    // MARK: - Properties

    weak var delegate: BackNavigationErrorViewDelegate?

    // MARK: - UI Components

    private lazy var headerView = BackNavigationHeaderView(title: "")
    private lazy var errorStateView = ErrorStateView()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        backgroundColor = .appBackground
        headerView.delegate = self
        errorStateView.delegate = self
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(errorStateView)
        addSubview(headerView)
    }

    private func setupConstraints() {
        constrainHeaderView()
        constrainErrorStateView()
    }

    private func constrainHeaderView() {
        constrain(headerView, self) { header, superview in
            header.top == superview.safeAreaLayoutGuide.top + 8
            header.leading == superview.leading
            header.trailing == superview.trailing
        }
    }

    private func constrainErrorStateView() {
        constrain(errorStateView, self) { error, superview in
            error.edges == superview.edges
        }
    }

    // MARK: - Configure

    func configure(viewModel: ViewModel) {
        headerView.setTitle(viewModel.navigationTitle)
        errorStateView.configure(
            viewModel: .init(
                title: viewModel.errorTitle,
                subtitle: Strings.Common.LoadError.subtitle,
                retryButtonTitle: Strings.Common.LoadError.retryButton
            )
        )
    }
}

// MARK: - BackNavigationHeaderViewDelegate

extension BackNavigationErrorView: BackNavigationHeaderViewDelegate {
    func didTapBack() {
        delegate?.didTapBack()
    }
}

// MARK: - ErrorStateViewDelegate

extension BackNavigationErrorView: ErrorStateViewDelegate {
    func didRequestRetry() {
        delegate?.didRequestRetry()
    }
}
