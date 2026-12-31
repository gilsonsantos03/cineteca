import UIKit
import Cartography

final class PremiereCell: UITableViewCell {

    // MARK: - Properties

    static let reuseId = "PremiereCell"

    var cardDelegate: PremiereCardViewDelegate? {
        get { cardView.delegate }
        set { cardView.delegate = newValue }
    }

    // MARK: - UI Components

    private lazy var cardView = PremiereCardView()

    // MARK: - Initialization

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        backgroundColor = .clear
        selectionStyle = .none
        contentView.addSubview(cardView)
        constrain(cardView, contentView) { card, container in
            card.top == container.top
            card.leading == container.leading + 20
            card.trailing == container.trailing - 20
            card.bottom == container.bottom - 12 ~ LayoutPriority(999)
        }
    }

    // MARK: - Configure

    func configure(viewModel: PremieresModels.PremiereViewModel) {
        cardView.configure(viewModel: viewModel)
    }
}
