import UIKit
import Cartography

protocol PremieresTabsViewDelegate: AnyObject {
    func didSelectTab(_ tab: PremieresModels.Tab)
}

final class PremieresTabsView: UIView {

    // MARK: - Properties

    weak var delegate: PremieresTabsViewDelegate?
    private var selectedTab = PremieresModels.Tab.calendar

    // MARK: - UI Components

    private lazy var buttons = PremieresModels.Tab.allCases.map(makeButton)

    private lazy var buttonsStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: buttons)
        stack.distribution = .fillEqually
        return stack
    }()

    private lazy var indicatorView: UIView = {
        let view = UIView()
        view.backgroundColor = .accentYellow
        return view
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateIndicator()
    }

    // MARK: - Setup

    private func setup() {
        addSubview(buttonsStack)
        addSubview(indicatorView)
        constrainButtonsStack()
        constrainIndicatorView()
        updateButtons()
    }

    private func constrainButtonsStack() {
        constrain(buttonsStack, self) { stack, superview in
            stack.top == superview.top
            stack.leading == superview.leading
            stack.trailing == superview.trailing
            stack.bottom == superview.bottom - 2
            stack.height == 44
        }
    }

    private func constrainIndicatorView() {
        constrain(indicatorView, self) { indicator, superview in
            indicator.leading == superview.leading
            indicator.bottom == superview.bottom
            indicator.width == superview.width / CGFloat(PremieresModels.Tab.allCases.count)
            indicator.height == 2
        }
    }

    // MARK: - Public API

    func select(_ tab: PremieresModels.Tab) {
        selectedTab = tab
        updateButtons()
        updateIndicator()
    }

    // MARK: - Actions

    @objc private func didTapButton(_ sender: UIButton) {
        guard let tab = PremieresModels.Tab(rawValue: sender.tag), tab != selectedTab else { return }
        delegate?.didSelectTab(tab)
    }

    // MARK: - Helpers

    private func updateButtons() {
        buttons.forEach { button in
            let isSelected = button.tag == selectedTab.rawValue
            button.configuration?.baseForegroundColor = isSelected ? .accentYellow : .textSecondary
            button.accessibilityTraits = isSelected ? [.button, .selected] : .button
        }
    }

    private func updateIndicator() {
        indicatorView.transform = CGAffineTransform(
            translationX: indicatorView.bounds.width * CGFloat(selectedTab.rawValue),
            y: 0
        )
    }

    private func makeButton(for tab: PremieresModels.Tab) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.title = title(for: tab)
        configuration.titleLineBreakMode = .byTruncatingTail
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = .systemFont(ofSize: 15, weight: .semibold)
            return attributes
        }
        let button = UIButton(configuration: configuration)
        button.tag = tab.rawValue
        button.addTarget(self, action: #selector(didTapButton(_:)), for: .touchUpInside)
        return button
    }

    private func title(for tab: PremieresModels.Tab) -> String {
        switch tab {
        case .calendar: return Strings.PremieresScene.Tab.calendar
        case .watchlist: return Strings.PremieresScene.Tab.watchlist
        }
    }
}
