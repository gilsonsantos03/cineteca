import UIKit
import Cartography

protocol NotificationSettingsViewDelegate: AnyObject {
    func didTapBack()
    func didChangeRelease(isEnabled: Bool)
    func didTapOpenSettings()
}

final class NotificationSettingsView: UIView {

    // MARK: - Properties

    weak var delegate: NotificationSettingsViewDelegate?

    // MARK: - UI Components

    private lazy var headerView = BackNavigationHeaderView(title: Strings.NotificationSettingsScene.title)

    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        return scrollView
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [releaseRowView, descriptionLabel, deniedStack])
        stack.axis = .vertical
        stack.spacing = 12
        stack.setCustomSpacing(24, after: descriptionLabel)
        return stack
    }()

    private lazy var releaseRowView: UIView = {
        let view = UIView()
        view.backgroundColor = .cardBackground
        view.layer.cornerRadius = 12
        return view
    }()

    private lazy var releaseTitleLabel: UILabel = {
        let label = UILabel()
        label.text = Strings.NotificationSettingsScene.Release.title
        label.font = .systemFont(ofSize: 16)
        label.textColor = .textPrimary
        label.numberOfLines = 0
        return label
    }()

    private lazy var releaseSwitch: UISwitch = {
        let control = UISwitch()
        control.onTintColor = .accentYellow
        control.accessibilityLabel = Strings.NotificationSettingsScene.Release.title
        control.addTarget(self, action: #selector(didChangeReleaseSwitch), for: .valueChanged)
        return control
    }()

    private lazy var descriptionLabel = makeSecondaryLabel(
        text: Strings.NotificationSettingsScene.Release.description
    )

    private lazy var deniedLabel = makeSecondaryLabel(
        text: Strings.NotificationSettingsScene.Denied.message
    )

    private lazy var openSettingsButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(Strings.NotificationSettingsScene.Denied.button, for: .normal)
        button.setTitleColor(.black, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.backgroundColor = .accentYellow
        button.layer.cornerRadius = 22
        button.addTarget(self, action: #selector(didTapOpenSettings), for: .touchUpInside)
        return button
    }()

    private lazy var deniedStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [deniedLabel, openSettingsButton])
        stack.axis = .vertical
        stack.spacing = 12
        stack.isHidden = true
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
        headerView.delegate = self
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(headerView)
        addSubview(scrollView)
        scrollView.addSubview(contentStack)
        releaseRowView.addSubview(releaseTitleLabel)
        releaseRowView.addSubview(releaseSwitch)
    }

    private func setupConstraints() {
        constrainHeaderView()
        constrainScrollView()
        constrainContentStack()
        constrainReleaseRow()
        constrainOpenSettingsButton()
    }

    private func constrainHeaderView() {
        constrain(headerView, self) { header, superview in
            header.top == superview.safeAreaLayoutGuide.top + 8
            header.leading == superview.leading
            header.trailing == superview.trailing
        }
    }

    private func constrainScrollView() {
        constrain(scrollView, headerView, self) { scroll, header, superview in
            scroll.top == header.bottom + 16
            scroll.bottom == superview.bottom
            scroll.leading == superview.leading
            scroll.trailing == superview.trailing
        }
    }

    private func constrainContentStack() {
        constrain(contentStack, scrollView) { stack, scroll in
            stack.top == scroll.top
            stack.leading == scroll.leading + 20
            stack.trailing == scroll.trailing - 20
            stack.bottom == scroll.bottom - 24
            stack.width == scroll.width - 40
        }
    }

    private func constrainReleaseRow() {
        constrain(releaseTitleLabel, releaseSwitch, releaseRowView) { label, control, row in
            label.top == row.top + 18
            label.bottom == row.bottom - 18
            label.leading == row.leading + 16
            label.trailing <= control.leading - 12
            control.trailing == row.trailing - 16
            control.centerY == row.centerY
        }
        releaseSwitch.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func constrainOpenSettingsButton() {
        constrain(openSettingsButton) { button in
            button.height == 44
        }
    }

    // MARK: - Public API

    func showContent(viewModel: NotificationSettingsModels.FetchSettings.ViewModel) {
        releaseSwitch.setOn(viewModel.isReleaseEnabled, animated: window != nil)
        deniedStack.isHidden = !viewModel.isPermissionDenied
    }

    // MARK: - Actions

    @objc private func didChangeReleaseSwitch() {
        delegate?.didChangeRelease(isEnabled: releaseSwitch.isOn)
    }

    @objc private func didTapOpenSettings() {
        delegate?.didTapOpenSettings()
    }

    // MARK: - Helpers

    private func makeSecondaryLabel(text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 13)
        label.textColor = .textSecondary
        label.numberOfLines = 0
        return label
    }
}

// MARK: - BackNavigationHeaderViewDelegate

extension NotificationSettingsView: BackNavigationHeaderViewDelegate {
    func didTapBack() {
        delegate?.didTapBack()
    }
}
