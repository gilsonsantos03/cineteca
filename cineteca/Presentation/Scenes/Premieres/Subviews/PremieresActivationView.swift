import UIKit
import Cartography

protocol PremieresActivationViewDelegate: AnyObject {
    func didTapActivate()
}

final class PremieresActivationView: UIView {

    // MARK: - Properties

    weak var delegate: PremieresActivationViewDelegate?

    // MARK: - UI Components

    private lazy var messageLabel: UILabel = {
        let label = UILabel()
        label.text = Strings.PremieresScene.Activation.message
        label.font = .systemFont(ofSize: 14)
        label.textColor = .textPrimary
        label.numberOfLines = 0
        return label
    }()

    private lazy var activateButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(Strings.PremieresScene.Activation.button, for: .normal)
        button.setTitleColor(.black, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        button.backgroundColor = .accentYellow
        button.layer.cornerRadius = 22
        button.addTarget(self, action: #selector(didTapActivate), for: .touchUpInside)
        return button
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        backgroundColor = .cardBackground
        layer.cornerRadius = 12
        addSubview(messageLabel)
        addSubview(activateButton)
        setupConstraints()
    }

    private func setupConstraints() {
        constrain(messageLabel, activateButton, self) { label, button, superview in
            label.top == superview.top + 16
            label.leading == superview.leading + 16
            label.trailing == superview.trailing - 16
            button.top == label.bottom + 12
            button.leading == superview.leading + 16
            button.trailing == superview.trailing - 16
            button.height == 44
            button.bottom == superview.bottom - 16
        }
    }

    // MARK: - Actions

    @objc private func didTapActivate() {
        delegate?.didTapActivate()
    }
}
