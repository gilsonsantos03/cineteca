import UIKit
import Cartography

protocol PremieresWatchlistViewDelegate: AnyObject {
    func didTapActivate()
    func didSelectMovie(id movieId: Int)
}

final class PremieresWatchlistView: UIView {

    // MARK: - Properties

    weak var delegate: PremieresWatchlistViewDelegate?

    // MARK: - UI Components

    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        return scrollView
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [
            activationView,
            releasedStack,
            upcomingStack
        ])
        stack.axis = .vertical
        stack.spacing = 24
        return stack
    }()

    private lazy var activationView: PremieresActivationView = {
        let view = PremieresActivationView()
        view.isHidden = true
        return view
    }()

    private lazy var releasedStack = makeSectionStack()
    private lazy var upcomingStack = makeSectionStack()

    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = Strings.PremieresScene.empty
        label.font = .systemFont(ofSize: 15)
        label.textColor = .textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        label.isHidden = true
        return label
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
        activationView.delegate = self
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(scrollView)
        addSubview(emptyStateLabel)
        scrollView.addSubview(contentStack)
    }

    private func setupConstraints() {
        constrainScrollView()
        constrainContentStack()
        constrainEmptyStateLabel()
    }

    private func constrainScrollView() {
        constrain(scrollView, self) { scroll, superview in
            scroll.edges == superview.edges
        }
    }

    private func constrainContentStack() {
        constrain(contentStack, scrollView) { stack, scroll in
            stack.top == scroll.top + 16
            stack.leading == scroll.leading + 20
            stack.trailing == scroll.trailing - 20
            stack.bottom == scroll.bottom - 24
            stack.width == scroll.width - 40
        }
    }

    private func constrainEmptyStateLabel() {
        constrain(emptyStateLabel, self) { label, superview in
            label.centerY == superview.centerY
            label.leading == superview.leading + 40
            label.trailing == superview.trailing - 40
        }
    }

    // MARK: - Public API

    func showContent(viewModel: PremieresModels.FetchPremieres.ViewModel) {
        activationView.isHidden = !viewModel.isActivationVisible
        emptyStateLabel.isHidden = !viewModel.premieres.isEmpty || !viewModel.upcomingReleases.isEmpty
        configure(
            releasedStack,
            title: Strings.PremieresScene.Release.title,
            premieres: viewModel.premieres
        )
        configure(
            upcomingStack,
            title: Strings.PremieresScene.Upcoming.title,
            premieres: viewModel.upcomingReleases
        )
    }

    // MARK: - Helpers

    private func configure(
        _ stack: UIStackView,
        title: String,
        premieres: [PremieresModels.PremiereViewModel]
    ) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        stack.isHidden = premieres.isEmpty
        guard !premieres.isEmpty else { return }

        stack.addArrangedSubview(makeSectionTitleLabel(text: title))
        premieres.forEach { premiere in
            let card = PremiereCardView()
            card.delegate = self
            card.configure(viewModel: premiere)
            stack.addArrangedSubview(card)
        }
    }

    private func makeSectionStack() -> UIStackView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        return stack
    }

    private func makeSectionTitleLabel(text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 18, weight: .bold)
        label.textColor = .textPrimary
        label.accessibilityTraits = .header
        return label
    }
}

// MARK: - PremieresActivationViewDelegate, PremiereCardViewDelegate

extension PremieresWatchlistView: PremieresActivationViewDelegate, PremiereCardViewDelegate {
    func didTapActivate() {
        delegate?.didTapActivate()
    }

    func didSelectMovie(id movieId: Int) {
        delegate?.didSelectMovie(id: movieId)
    }
}
