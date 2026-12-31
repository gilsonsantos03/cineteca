import UIKit
import Cartography

protocol PremieresCalendarStatusViewDelegate: AnyObject {
    func didTapRetry()
}

final class PremieresCalendarStatusView: UIView {
    enum Status {
        case loading
        case empty
        case error
    }

    // MARK: - Properties

    weak var delegate: PremieresCalendarStatusViewDelegate?

    // MARK: - UI Components

    private lazy var loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.color = .accentYellow
        indicator.hidesWhenStopped = true
        return indicator
    }()

    private lazy var messageLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 15)
        label.textColor = .textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private lazy var retryButton: UIButton = {
        let button = MinimumHitAreaButton(type: .system)
        button.setTitle(Strings.HomeScene.Error.retryButton, for: .normal)
        button.setTitleColor(.accentYellow, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.addTarget(self, action: #selector(didTapRetry), for: .touchUpInside)
        return button
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [loadingIndicator, messageLabel, retryButton])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        return stack
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        addSubview(contentStack)
        constrain(contentStack, self) { stack, superview in
            stack.centerY == superview.centerY
            stack.leading == superview.leading + 40 ~ LayoutPriority(999)
            stack.trailing == superview.trailing - 40 ~ LayoutPriority(999)
        }
    }

    // MARK: - Public API

    func show(_ status: Status) {
        messageLabel.isHidden = status == .loading
        retryButton.isHidden = status != .error
        switch status {
        case .loading:
            loadingIndicator.startAnimating()
        case .empty:
            loadingIndicator.stopAnimating()
            messageLabel.text = Strings.PremieresScene.Calendar.empty
        case .error:
            loadingIndicator.stopAnimating()
            messageLabel.text = Strings.PremieresScene.Calendar.error
        }
    }

    // MARK: - Actions

    @objc private func didTapRetry() {
        delegate?.didTapRetry()
    }
}
