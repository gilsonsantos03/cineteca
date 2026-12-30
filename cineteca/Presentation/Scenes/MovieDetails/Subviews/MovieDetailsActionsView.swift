import UIKit
import Cartography

protocol MovieDetailsActionsViewDelegate: AnyObject {
    func didTapRate()
    func didTapFavorite()
    func didTapWatchlist()
}

final class MovieDetailsActionsView: UIStackView {

    // MARK: - Properties

    weak var delegate: MovieDetailsActionsViewDelegate?

    private(set) var isFavoriteSelected = false
    private(set) var isWatchlistSelected = false

    private enum ActionKind: String {
        case rate
        case favorite
        case watchlist

        var title: String {
            switch self {
            case .rate:
                Strings.MovieDetailsScene.Action.rate
            case .favorite:
                Strings.MovieDetailsScene.Action.like
            case .watchlist:
                Strings.MovieDetailsScene.Action.watchlist
            }
        }

        var symbol: String {
            switch self {
            case .rate:
                "star"
            case .favorite:
                "heart"
            case .watchlist:
                "plus"
            }
        }

        var selectedSymbol: String {
            switch self {
            case .rate:
                "star.fill"
            case .favorite:
                "heart.fill"
            case .watchlist:
                "checkmark"
            }
        }

        var iconColor: UIColor {
            switch self {
            case .rate:
                .accentYellow
            case .favorite:
                .systemRed
            case .watchlist:
                .textPrimary
            }
        }
    }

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
        axis = .horizontal
        spacing = 12
        distribution = .fillEqually
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addArrangedSubview(rateButton)
        addArrangedSubview(favoriteButton)
        addArrangedSubview(watchlistButton)
    }

    private func setupConstraints() {
        constrainSelf()
    }

    private func constrainSelf() {
        constrain(self) { view in
            view.height == 76
        }
    }

    // MARK: - Actions

    @objc private func didTapRate(_ sender: UIButton) {
        delegate?.didTapRate()
    }

    @objc private func didTapFavorite(_ sender: UIButton) {
        delegate?.didTapFavorite()
    }

    @objc private func didTapWatchlist(_ sender: UIButton) {
        delegate?.didTapWatchlist()
    }

    // MARK: - Configure

    func configure(activity: MovieDetailsModels.ActivityViewModel, animated: Bool = false) {
        let shouldBounceFavorite = animated && activity.isFavorite && !isFavoriteSelected
        let shouldBounceWatchlist = animated && activity.isInWatchlist && !isWatchlistSelected
        isFavoriteSelected = activity.isFavorite
        isWatchlistSelected = activity.isInWatchlist

        rateButton.isSelected = activity.rating != nil
        favoriteButton.isSelected = activity.isFavorite
        watchlistButton.isSelected = activity.isInWatchlist
        favoriteButton.isEnabled = activity.canFavorite
        favoriteButton.alpha = activity.canFavorite ? 1 : 0.45
        favoriteButton.accessibilityHint = activity.canFavorite
            ? nil
            : Strings.MovieDetailsScene.Favorite.disabledHint

        applyStyle(
            to: rateButton,
            kind: .rate,
            isSelected: activity.rating != nil,
            title: activity.rating.map { String(format: "%.1f", $0) }
        )
        applyStyle(to: favoriteButton, kind: .favorite, isSelected: activity.isFavorite)
        applyStyle(to: watchlistButton, kind: .watchlist, isSelected: activity.isInWatchlist)

        if shouldBounceFavorite {
            favoriteButton.bounceSymbol()
        }
        if shouldBounceWatchlist {
            watchlistButton.bounceSymbol()
        }
    }

    // MARK: - Helpers

    private lazy var rateButton = makeButton(kind: .rate, selector: #selector(didTapRate))
    private lazy var favoriteButton = makeButton(kind: .favorite, selector: #selector(didTapFavorite))
    private lazy var watchlistButton = makeButton(kind: .watchlist, selector: #selector(didTapWatchlist))

    private func makeButton(kind: ActionKind, selector: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.accessibilityIdentifier = kind.rawValue
        button.addTarget(self, action: selector, for: .touchUpInside)
        applyStyle(to: button, kind: kind, isSelected: false)
        return button
    }

    private func applyStyle(
        to button: UIButton,
        kind: ActionKind,
        isSelected: Bool,
        title: String? = nil
    ) {
        let symbol = isSelected ? kind.selectedSymbol : kind.symbol
        let symbolConfiguration = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        let icon = UIImage(systemName: symbol, withConfiguration: symbolConfiguration)?
            .withTintColor(kind.iconColor, renderingMode: .alwaysOriginal)

        var configuration = UIButton.Configuration.plain()
        configuration.image = icon
        configuration.title = title ?? kind.title
        configuration.imagePlacement = .top
        configuration.imagePadding = 6
        configuration.baseForegroundColor = .textPrimary
        configuration.background.backgroundColor = .cardBackground
        configuration.background.cornerRadius = 12
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = .systemFont(ofSize: 12, weight: .medium)
            attributes.foregroundColor = .textPrimary
            return attributes
        }
        button.configuration = configuration
    }
}
