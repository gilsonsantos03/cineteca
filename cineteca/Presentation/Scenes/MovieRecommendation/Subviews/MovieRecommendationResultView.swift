import UIKit
import Cartography

protocol MovieRecommendationResultViewDelegate: AnyObject {
    func didSelectRecommendedMovie()
    func didRequestNewRecommendation()
}

final class MovieRecommendationResultView: UIView {

    // MARK: - Properties

    weak var delegate: MovieRecommendationResultViewDelegate?

    // MARK: - UI Components

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        return stack
    }()

    private lazy var posterImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.backgroundColor = .cardBackground
        imageView.layer.cornerRadius = 18
        imageView.accessibilityLabel = Strings.MovieRecommendationScene.detailsButton
        return imageView
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.textColor = .textPrimary
        label.font = .preferredFont(forTextStyle: .title2)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }()

    private lazy var metadataLabel: UILabel = {
        let label = UILabel()
        label.textColor = .textSecondary
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    private lazy var explanationLabel: UILabel = {
        let label = UILabel()
        label.textColor = .textPrimary
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }()

    private lazy var detailsButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(Strings.MovieRecommendationScene.detailsButton, for: .normal)
        button.setTitleColor(.black, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.backgroundColor = .accentYellow
        button.layer.cornerRadius = 22
        button.addTarget(self, action: #selector(detailsTapped), for: .touchUpInside)
        button.accessibilityIdentifier = "movieRecommendation.detailsButton"
        return button
    }()

    private lazy var newRecommendationButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(Strings.MovieRecommendationScene.newRecommendation, for: .normal)
        button.setTitleColor(.textPrimary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.backgroundColor = .cardBackground
        button.layer.cornerRadius = 22
        button.addTarget(self, action: #selector(newRecommendationTapped), for: .touchUpInside)
        button.accessibilityIdentifier = "movieRecommendation.newRecommendationButton"
        return button
    }()

    private lazy var buttonsStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [detailsButton, newRecommendationButton])
        stack.axis = .vertical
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
        setupSubviews()
        setupConstraints()
        setupResultTapTargets()
    }

    private func setupSubviews() {
        addSubview(contentStack)
        contentStack.addArrangedSubview(posterImageView)
        contentStack.addArrangedSubview(titleLabel)
        contentStack.addArrangedSubview(metadataLabel)
        contentStack.addArrangedSubview(explanationLabel)
        contentStack.addArrangedSubview(buttonsStack)
        contentStack.setCustomSpacing(24, after: explanationLabel)
    }

    private func setupConstraints() {
        constrainContentStack()
        constrainPosterImageView()
        constrainDetailsButton()
        constrainNewRecommendationButton()
    }

    private func constrainDetailsButton() {
        constrain(detailsButton) { button in
            button.height == 44
        }
    }

    private func constrainNewRecommendationButton() {
        constrain(newRecommendationButton) { button in
            button.height == 44
        }
    }

    private func constrainContentStack() {
        constrain(contentStack, self) { stack, superview in
            stack.edges == superview.edges
        }
    }

    private func constrainPosterImageView() {
        constrain(posterImageView) { imageView in
            imageView.height == 260
        }
    }

    private func setupResultTapTargets() {
        [posterImageView, titleLabel, metadataLabel, explanationLabel].forEach { view in
            view.isUserInteractionEnabled = true
            view.addGestureRecognizer(
                UITapGestureRecognizer(target: self, action: #selector(resultTapped))
            )
        }
    }

    // MARK: - Configure

    func configure(viewModel: MovieRecommendationModels.Generate.ResultViewModel) {
        posterImageView.loadImage(from: viewModel.posterURL)
        posterImageView.accessibilityLabel = viewModel.title
        titleLabel.text = viewModel.title
        metadataLabel.text = "★ \(viewModel.rating)  ·  \(viewModel.year)"
        explanationLabel.text = viewModel.explanation
    }

    // MARK: - Actions

    @objc private func detailsTapped() {
        delegate?.didSelectRecommendedMovie()
    }

    @objc private func newRecommendationTapped() {
        delegate?.didRequestNewRecommendation()
    }

    @objc private func resultTapped() {
        delegate?.didSelectRecommendedMovie()
    }
}
