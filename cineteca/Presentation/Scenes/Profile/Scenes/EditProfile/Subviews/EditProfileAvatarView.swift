import UIKit
import Cartography

protocol EditProfileAvatarViewDelegate: AnyObject {
    func didTapChangePhoto()
}

final class EditProfileAvatarView: UIView {

    // MARK: - Properties

    weak var delegate: EditProfileAvatarViewDelegate?

    var photoMenuSourceView: UIView { cameraButton }

    // MARK: - UI Components

    private lazy var avatarContainerView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 50
        view.layer.borderWidth = 2
        view.layer.borderColor = UIColor.accentYellow.cgColor
        view.clipsToBounds = true
        return view
    }()

    private lazy var avatarImageView = AvatarImageView(frame: .zero)

    private lazy var cameraButton: UIButton = {
        let button = MinimumHitAreaButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        button.setImage(UIImage(systemName: "camera.fill", withConfiguration: config), for: .normal)
        button.tintColor = .black
        button.backgroundColor = .accentYellow
        button.layer.cornerRadius = 16
        button.accessibilityLabel = Strings.EditProfileScene.Photo.change
        button.addTarget(self, action: #selector(didTapChangePhoto), for: .touchUpInside)
        return button
    }()

    private lazy var loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.color = .accentYellow
        indicator.hidesWhenStopped = true
        return indicator
    }()

    private lazy var hintLabel: UILabel = {
        let label = UILabel()
        label.text = Strings.EditProfileScene.changePhotoHint
        label.font = .systemFont(ofSize: 13)
        label.textColor = .textSecondary
        label.textAlignment = .center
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
        backgroundColor = .clear
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(avatarContainerView)
        avatarContainerView.addSubview(avatarImageView)
        avatarContainerView.addSubview(loadingIndicator)
        addSubview(cameraButton)
        addSubview(hintLabel)
    }

    private func setupConstraints() {
        constrainAvatarContainerView()
        constrainAvatarImageView()
        constrainLoadingIndicator()
        constrainCameraButton()
        constrainHintLabel()
    }

    private func constrainAvatarContainerView() {
        constrain(avatarContainerView, self) { avatar, superview in
            avatar.top == superview.top
            avatar.centerX == superview.centerX
            avatar.width == 100
            avatar.height == 100
        }
    }

    private func constrainAvatarImageView() {
        constrain(avatarImageView, avatarContainerView) { image, container in
            image.edges == container.edges
        }
    }

    private func constrainLoadingIndicator() {
        constrain(loadingIndicator, avatarContainerView) { indicator, container in
            indicator.centerX == container.centerX
            indicator.centerY == container.centerY
        }
    }

    private func constrainCameraButton() {
        constrain(cameraButton, avatarContainerView) { button, avatar in
            button.trailing == avatar.trailing + 2
            button.bottom == avatar.bottom + 2
            button.width == 32
            button.height == 32
        }
    }

    private func constrainHintLabel() {
        constrain(hintLabel, avatarContainerView, self) { label, avatar, superview in
            label.top == avatar.bottom + 12
            label.leading == superview.leading + 20
            label.trailing == superview.trailing - 20
            label.bottom == superview.bottom
        }
    }

    // MARK: - Configure

    func configure(avatarURL: URL?) {
        avatarImageView.configure(url: avatarURL)
    }

    func configure(photo: UIImage?) {
        avatarImageView.configure(image: photo)
    }

    func setLoading(_ isLoading: Bool) {
        avatarImageView.alpha = isLoading ? 0.4 : 1
        guard isLoading else {
            loadingIndicator.stopAnimating()
            return
        }
        loadingIndicator.startAnimating()
    }

    func setChangePhotoEnabled(_ isEnabled: Bool) {
        cameraButton.isEnabled = isEnabled
    }

    // MARK: - Actions

    @objc private func didTapChangePhoto() {
        delegate?.didTapChangePhoto()
    }
}
