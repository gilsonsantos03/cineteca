import UIKit
import Cartography

final class MovieDetailsSkeletonView: UIView {

    // MARK: - UI Components

    private lazy var headerContainerView = UIView()
    private lazy var backdropShimmer = ShimmerView(cornerRadius: 0)
    private lazy var posterShimmer = ShimmerView(cornerRadius: 10)
    private lazy var titleShimmer = ShimmerView(cornerRadius: 6)
    private lazy var metadataShimmer = ShimmerView(cornerRadius: 4)
    private lazy var genresShimmer = ShimmerView(cornerRadius: 4)

    private lazy var actionsStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: (0..<3).map { _ in makeShimmer(height: 76, cornerRadius: 12) })
        stack.axis = .horizontal
        stack.spacing = 12
        stack.distribution = .fillEqually
        return stack
    }()

    private lazy var ratingShimmer = makeShimmer(
        height: MovieDetailsCardMetrics.height,
        cornerRadius: MovieDetailsCardMetrics.cornerRadius
    )

    private lazy var providersStack = makeSection(
        content: [
            makeRow(count: 3, width: 84, height: 32, spacing: 6, cornerRadius: 16),
            makeRow(count: 6, width: 76, height: 82, spacing: 12, cornerRadius: 12)
        ]
    )

    private lazy var overviewStack = makeSection(
        content: (0..<3).map { _ in makeShimmer(height: 14, cornerRadius: 4) }
    )

    private lazy var detailsStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [
            actionsStack,
            ratingShimmer,
            providersStack,
            overviewStack
        ])
        stack.axis = .vertical
        stack.spacing = 26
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
        backgroundColor = .appBackground
        clipsToBounds = true
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        headerContainerView.addSubview(backdropShimmer)
        headerContainerView.addSubview(posterShimmer)
        headerContainerView.addSubview(titleShimmer)
        headerContainerView.addSubview(metadataShimmer)
        headerContainerView.addSubview(genresShimmer)
        addSubview(headerContainerView)
        addSubview(detailsStack)
    }

    private func setupConstraints() {
        constrainHeaderContainerView()
        constrainBackdropShimmer()
        constrainPosterShimmer()
        constrainTitleShimmer()
        constrainMetadataShimmer()
        constrainGenresShimmer()
        constrainDetailsStack()
    }

    private func constrainHeaderContainerView() {
        constrain(headerContainerView, self) { header, superview in
            header.top == superview.top
            header.leading == superview.leading
            header.trailing == superview.trailing
            header.height == 370
        }
    }

    private func constrainBackdropShimmer() {
        constrain(backdropShimmer, posterShimmer, headerContainerView) { backdrop, poster, header in
            backdrop.top == header.top
            backdrop.leading == header.leading
            backdrop.trailing == header.trailing
            backdrop.bottom == poster.top - 20
        }
    }

    private func constrainPosterShimmer() {
        constrain(posterShimmer, headerContainerView) { poster, header in
            poster.leading == header.leading + 20
            poster.bottom == header.bottom - 20
            poster.width == 100
            poster.height == 150
        }
    }

    private func constrainTitleShimmer() {
        constrain(titleShimmer, metadataShimmer, headerContainerView) { title, metadata, header in
            title.leading == metadata.leading
            title.trailing == header.trailing - 60
            title.bottom == metadata.top - 10
            title.height == 28
        }
    }

    private func constrainMetadataShimmer() {
        constrain(metadataShimmer, genresShimmer) { metadata, genres in
            metadata.leading == genres.leading
            metadata.bottom == genres.top - 10
            metadata.width == 120
            metadata.height == 14
        }
    }

    private func constrainGenresShimmer() {
        constrain(genresShimmer, posterShimmer) { genres, poster in
            genres.leading == poster.trailing + 14
            genres.bottom == poster.bottom
            genres.width == 160
            genres.height == 20
        }
    }

    private func constrainDetailsStack() {
        constrain(detailsStack, headerContainerView, self) { stack, header, superview in
            stack.top == header.bottom + 24
            stack.leading == superview.leading + 20
            stack.trailing == superview.trailing - 20
        }
    }

    // MARK: - Helpers

    private func makeShimmer(height: CGFloat, cornerRadius: CGFloat) -> ShimmerView {
        let shimmer = ShimmerView(cornerRadius: cornerRadius)
        constrain(shimmer) { shimmer in
            shimmer.height == height
        }
        return shimmer
    }

    private func makeRow(
        count: Int,
        width: CGFloat,
        height: CGFloat,
        spacing: CGFloat,
        cornerRadius: CGFloat
    ) -> UIView {
        let row = UIView()
        let stack = UIStackView(
            arrangedSubviews: (0..<count).map { _ in
                let shimmer = makeShimmer(height: height, cornerRadius: cornerRadius)
                constrain(shimmer) { shimmer in
                    shimmer.width == width
                }
                return shimmer
            }
        )
        stack.axis = .horizontal
        stack.spacing = spacing
        row.clipsToBounds = true
        row.addSubview(stack)
        constrain(stack, row) { stack, row in
            stack.top == row.top
            stack.leading == row.leading
            stack.bottom == row.bottom
        }
        return row
    }

    private func makeSection(content: [UIView]) -> UIStackView {
        let titleRow = makeRow(count: 1, width: 140, height: 18, spacing: 0, cornerRadius: 4)
        let stack = UIStackView(arrangedSubviews: [titleRow] + content)
        stack.axis = .vertical
        stack.spacing = 10
        return stack
    }
}
