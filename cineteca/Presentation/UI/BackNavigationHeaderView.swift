import UIKit
import Cartography

protocol BackNavigationHeaderViewDelegate: AnyObject {
    func didTapBack()
}

final class BackNavigationHeaderView: UIView {

    // MARK: - Properties

    weak var delegate: BackNavigationHeaderViewDelegate?

    // MARK: - UI Components

    private lazy var backButton: UIButton = {
        let button = MinimumHitAreaButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        button.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
        button.tintColor = .textPrimary
        button.backgroundColor = .surfaceOverlay
        button.layer.cornerRadius = 18
        button.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)
        return button
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.textColor = .textPrimary
        label.textAlignment = .center
        return label
    }()

    // MARK: - Initialization

    init(title: String) {
        super.init(frame: .zero)
        titleLabel.text = title
        setup()
    }

    required init?(coder: NSCoder) { nil }

    func setTitle(_ title: String) {
        titleLabel.text = title
    }

    // MARK: - Setup

    private func setup() {
        backgroundColor = .clear
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(backButton)
        addSubview(titleLabel)
    }

    private func setupConstraints() {
        constrainBackButton()
        constrainTitleLabel()
    }

    private func constrainBackButton() {
        constrain(backButton, self) { button, superview in
            button.top == superview.top
            button.leading == superview.leading + 20
            button.width == 36
            button.height == 36
            button.bottom == superview.bottom
        }
    }

    private func constrainTitleLabel() {
        constrain(titleLabel, backButton, self) { label, backButton, superview in
            label.centerX == superview.centerX
            label.centerY == backButton.centerY
            label.leading >= backButton.trailing + 12
            label.trailing <= superview.trailing - 20
        }
    }

    // MARK: - Hit Testing

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        super.point(inside: point, with: event)
            || backButton.point(inside: convert(point, to: backButton), with: event)
    }

    // MARK: - Actions

    @objc private func didTapBack() {
        delegate?.didTapBack()
    }
}
