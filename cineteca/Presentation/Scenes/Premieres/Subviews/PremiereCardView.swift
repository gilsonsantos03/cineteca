import UIKit
import Cartography

protocol PremiereCardViewDelegate: AnyObject {
    func didSelectMovie(id movieId: Int)
}

final class PremiereCardView: UIView {

    // MARK: - Properties

    weak var delegate: PremiereCardViewDelegate?
    private var movieId: Int?

    // MARK: - UI Components

    private lazy var posterImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.backgroundColor = .surfaceOverlay
        imageView.layer.cornerRadius = 8
        return imageView
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = .textPrimary
        label.numberOfLines = 2
        return label
    }()

    private lazy var messageLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14)
        label.textColor = .textSecondary
        label.numberOfLines = 2
        return label
    }()

    private lazy var textStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [titleLabel, messageLabel])
        stack.axis = .vertical
        stack.spacing = 4
        return stack
    }()

    private lazy var unreadIndicatorView: UIView = {
        let view = UIView()
        view.backgroundColor = .accentYellow
        view.layer.cornerRadius = 5
        return view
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
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(didTapCard)))
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(posterImageView)
        addSubview(textStack)
        addSubview(unreadIndicatorView)
    }

    private func setupConstraints() {
        constrainPosterImageView()
        constrainTextStack()
        constrainUnreadIndicatorView()
    }

    private func constrainPosterImageView() {
        constrain(posterImageView, self) { poster, superview in
            poster.top == superview.top + 12
            poster.bottom == superview.bottom - 12
            poster.leading == superview.leading + 12
            poster.width == 52
            poster.height == 78
        }
    }

    private func constrainTextStack() {
        constrain(textStack, posterImageView, unreadIndicatorView, self) { stack, poster, indicator, superview in
            stack.leading == poster.trailing + 12
            stack.trailing == indicator.leading - 12
            stack.centerY == superview.centerY
        }
    }

    private func constrainUnreadIndicatorView() {
        constrain(unreadIndicatorView, self) { indicator, superview in
            indicator.trailing == superview.trailing - 16
            indicator.centerY == superview.centerY
            indicator.width == 10
            indicator.height == 10
        }
    }

    // MARK: - Configure

    func configure(viewModel: PremieresModels.PremiereViewModel) {
        movieId = viewModel.movieId
        titleLabel.text = viewModel.title
        messageLabel.text = viewModel.message
        messageLabel.textColor = viewModel.isInWatchlist ? .accentYellow : .textSecondary
        messageLabel.isHidden = viewModel.message.isEmpty
        posterImageView.loadImage(from: viewModel.posterURL)
        unreadIndicatorView.isHidden = !viewModel.isUnread
    }

    // MARK: - Actions

    @objc private func didTapCard() {
        guard let movieId else { return }
        delegate?.didSelectMovie(id: movieId)
    }
}
