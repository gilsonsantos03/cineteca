import UIKit
import Cartography

final class MovieDetailsOverviewView: UIStackView {

    // MARK: - UI Components

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.text = Strings.MovieDetailsScene.Section.synopsis
        label.font = .systemFont(ofSize: 16, weight: .bold)
        label.textColor = .textPrimary
        return label
    }()

    private lazy var textLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14)
        label.textColor = .textSecondary
        label.numberOfLines = 3
        return label
    }()

    private lazy var readMoreButton: UIButton = {
        let button = MinimumHitAreaButton(type: .system)
        button.setTitle(Strings.MovieDetailsScene.Action.readMore, for: .normal)
        button.setTitleColor(.accentYellow, for: .normal)
        button.contentHorizontalAlignment = .leading
        button.addTarget(self, action: #selector(didTapReadMore), for: .touchUpInside)
        return button
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    // MARK: - Setup

    private func setup() {
        axis = .vertical
        spacing = 10
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addArrangedSubview(titleLabel)
        addArrangedSubview(textLabel)
        addArrangedSubview(readMoreButton)
    }

    private func setupConstraints() {
        constrainReadMoreButton()
    }

    private func constrainReadMoreButton() {
        constrain(readMoreButton) { button in
            button.height == 24
        }
    }

    // MARK: - Configure

    func configure(text: String) {
        textLabel.text = text
        readMoreButton.isHidden = text.isEmpty
    }

    // MARK: - Hit Testing

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        super.point(inside: point, with: event)
            || readMoreButton.point(inside: convert(point, to: readMoreButton), with: event)
    }

    // MARK: - Actions

    @objc private func didTapReadMore() {
        textLabel.numberOfLines = 0
        readMoreButton.isHidden = true
    }
}
