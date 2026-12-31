import UIKit
import Cartography

protocol MyReviewsViewDelegate: AnyObject {
    func didTapBack()
    func didRequestRetry()
    func didSelectReview(_ review: MyReviewsModels.ReviewCardViewModel)
}

final class MyReviewsView: UIView {

    // MARK: - Properties

    weak var delegate: MyReviewsViewDelegate?

    // MARK: - UI Components

    private lazy var contentView = MyReviewsContentView()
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
                navigationTitle: Strings.MyReviewsScene.title,
                errorTitle: Strings.MyReviewsScene.loadErrorTitle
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

    func showContent(content: MyReviewsModels.FetchReviews.ViewModel.Content) {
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
}

// MARK: - BackNavigationErrorViewDelegate

extension MyReviewsView: BackNavigationErrorViewDelegate {
    func didRequestRetry() {
        delegate?.didRequestRetry()
    }
}

// MARK: - MyReviewsContentViewDelegate

extension MyReviewsView: MyReviewsContentViewDelegate {
    func didTapBack() {
        delegate?.didTapBack()
    }

    func didSelectReview(_ review: MyReviewsModels.ReviewCardViewModel) {
        delegate?.didSelectReview(review)
    }
}
