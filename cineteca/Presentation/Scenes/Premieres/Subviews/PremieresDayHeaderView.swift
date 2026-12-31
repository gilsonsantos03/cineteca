import UIKit
import Cartography

protocol PremieresDayHeaderViewDelegate: AnyObject {
    func didTapShowAll()
}

final class PremieresDayHeaderView: UITableViewHeaderFooterView {

    // MARK: - Properties

    static let reuseId = "PremieresDayHeaderView"

    weak var delegate: PremieresDayHeaderViewDelegate?

    // MARK: - UI Components

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 18, weight: .bold)
        label.textColor = .textPrimary
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.8
        label.accessibilityTraits = .header
        return label
    }()

    private lazy var showAllButton: UIButton = {
        let button = MinimumHitAreaButton(type: .system)
        button.setTitle(Strings.PremieresScene.Calendar.showAll, for: .normal)
        button.setTitleColor(.accentYellow, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.addTarget(self, action: #selector(didTapShowAll), for: .touchUpInside)
        return button
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [titleLabel, showAllButton])
        stack.alignment = .center
        stack.spacing = 12
        return stack
    }()

    // MARK: - Initialization

    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        contentView.addSubview(contentStack)
        constrain(contentStack, contentView) { stack, container in
            stack.top == container.top + 12
            stack.leading == container.leading + 20
            stack.trailing == container.trailing - 20 ~ LayoutPriority(999)
            stack.bottom == container.bottom - 8 ~ LayoutPriority(999)
            stack.height == 32
        }
    }

    // MARK: - Configure

    func configure(title: String, showsAllButton: Bool) {
        titleLabel.text = title
        showAllButton.isHidden = !showsAllButton
    }

    // MARK: - Actions

    @objc private func didTapShowAll() {
        delegate?.didTapShowAll()
    }
}
