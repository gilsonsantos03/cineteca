import UIKit
import Cartography

protocol MovieCatalogLoadingFooterViewDelegate: AnyObject {
    func didTapLoadMore()
}

final class MovieCatalogLoadingFooterView: UICollectionReusableView {
    static let reuseId = "MovieCatalogLoadingFooterView"

    // MARK: - Properties

    weak var delegate: MovieCatalogLoadingFooterViewDelegate?

    // MARK: - UI Components

    private lazy var loadMoreButton: UIButton = {
        let button = UIButton(configuration: makeButtonConfiguration())
        button.maximumContentSizeCategory = .accessibilityMedium
        button.addTarget(self, action: #selector(didTapLoadMore), for: .touchUpInside)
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
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(loadMoreButton)
    }

    private func setupConstraints() {
        constrainLoadMoreButton()
    }

    private func constrainLoadMoreButton() {
        constrain(loadMoreButton, self) { button, container in
            button.centerX == container.centerX
            button.centerY == container.centerY
            button.height == 44
        }
    }

    // MARK: - Configure

    func setLoading(_ isLoading: Bool) {
        loadMoreButton.isUserInteractionEnabled = !isLoading
        loadMoreButton.configuration?.showsActivityIndicator = isLoading
    }

    // MARK: - Helpers

    private func makeButtonConfiguration() -> UIButton.Configuration {
        var configuration = UIButton.Configuration.gray()
        configuration.title = Strings.MovieCatalogScene.loadMore
        configuration.image = UIImage(
            systemName: "chevron.down",
            withConfiguration: UIImage.SymbolConfiguration(textStyle: .caption1, scale: .medium)
        )
        configuration.imagePlacement = .trailing
        configuration.imagePadding = 6
        configuration.imageColorTransformer = UIConfigurationColorTransformer { _ in .accentYellow }
        configuration.activityIndicatorColorTransformer = UIConfigurationColorTransformer { _ in .accentYellow }
        configuration.baseForegroundColor = .textPrimary
        configuration.baseBackgroundColor = .cardBackground
        configuration.cornerStyle = .capsule
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFontMetrics(forTextStyle: .subheadline)
                .scaledFont(for: .systemFont(ofSize: 15, weight: .medium))
            return attributes
        }
        return configuration
    }

    // MARK: - Actions

    @objc private func didTapLoadMore() {
        delegate?.didTapLoadMore()
    }
}
