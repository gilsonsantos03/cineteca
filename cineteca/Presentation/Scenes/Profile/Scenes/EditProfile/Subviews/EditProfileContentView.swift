import UIKit
import Cartography

protocol EditProfileContentViewDelegate: AnyObject {
    func didTapBack()
    func didTapCancel()
    func didTapSave(
        username: String,
        displayName: String,
        bio: String,
        favoriteFilm: EditProfileModels.FavoriteFilmViewModel?,
        photoChange: EditProfileModels.PhotoChange
    )
    func didTapChangePhoto()
    func didTapChangeFavoriteFilm()
}

final class EditProfileContentView: UIView {

    // MARK: - Properties

    weak var delegate: EditProfileContentViewDelegate?

    var photoMenuSourceView: UIView { avatarView.photoMenuSourceView }

    var hasPhoto: Bool {
        switch photoChange {
        case .unchanged:
            return savedAvatarURL != nil
        case .selected:
            return true
        case .removed:
            return false
        }
    }

    // MARK: - UI Components

    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.backgroundColor = .appBackground
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .onDrag
        return scrollView
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 24
        return stack
    }()

    private lazy var headerView = EditProfileHeaderView()
    private lazy var avatarView = EditProfileAvatarView()
    private lazy var favoriteFilmView = EditProfileFavoriteFilmView()

    private lazy var usernameField = EditProfileFormFieldView(
        title: Strings.EditProfileScene.Field.username,
        style: .singleLine
    )

    private lazy var displayNameField = EditProfileFormFieldView(
        title: Strings.EditProfileScene.Field.displayName,
        style: .singleLine
    )

    private lazy var bioField = EditProfileFormFieldView(
        title: Strings.EditProfileScene.Field.bio,
        style: .multiline
    )

    private lazy var saveButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(Strings.EditProfileScene.saveChanges, for: .normal)
        button.setTitleColor(.black, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.backgroundColor = .accentYellow
        button.layer.cornerRadius = 22
        button.accessibilityLabel = Strings.EditProfileScene.saveChanges
        button.addTarget(self, action: #selector(didTapSave), for: .touchUpInside)
        return button
    }()

    private lazy var savingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.color = .black
        indicator.hidesWhenStopped = true
        return indicator
    }()

    private lazy var cancelButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(Strings.EditProfileScene.cancel, for: .normal)
        button.setTitleColor(.textPrimary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.backgroundColor = .cardBackground
        button.layer.cornerRadius = 22
        button.addTarget(self, action: #selector(didTapCancel), for: .touchUpInside)
        return button
    }()

    private var savedUsername = ""
    private var savedDisplayName = ""
    private var savedBio = ""
    private var savedFavoriteFilm: EditProfileModels.FavoriteFilmViewModel?
    private var selectedFavoriteFilm: EditProfileModels.FavoriteFilmViewModel?
    private var savedAvatarURL: URL?
    private var photoChange = EditProfileModels.PhotoChange.unchanged
    private var hasChanges = false
    private var isSaving = false
    private var isPhotoLoading = false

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
        avatarView.delegate = self
        favoriteFilmView.delegate = self
        usernameField.onTextChange = { [weak self] in
            self?.evaluateChanges()
        }
        displayNameField.onTextChange = { [weak self] in
            self?.evaluateChanges()
        }
        bioField.onTextChange = { [weak self] in
            self?.evaluateChanges()
        }
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(headerView)
        addSubview(scrollView)
        scrollView.addSubview(contentStack)

        contentStack.addArrangedSubview(avatarView)
        contentStack.addArrangedSubview(favoriteFilmView)
        contentStack.addArrangedSubview(makeFieldsContainer())
        contentStack.addArrangedSubview(makeButtonsContainer())
        contentStack.addArrangedSubview(makeSpacer(height: 24))
        saveButton.addSubview(savingIndicator)
    }

    private func setupConstraints() {
        constrainHeaderView()
        constrainScrollView()
        constrainContentStack()
        constrainSavingIndicator()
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
            stack.bottom == scroll.bottom
            stack.width == scroll.width - 40
        }
    }

    private func constrainSavingIndicator() {
        constrain(savingIndicator, saveButton) { indicator, button in
            indicator.centerX == button.centerX
            indicator.centerY == button.centerY
        }
    }

    // MARK: - Configure

    func configure(content: EditProfileModels.FetchProfile.ViewModel.Content) {
        savedUsername = content.username
        savedDisplayName = content.displayName
        savedBio = content.bio
        savedFavoriteFilm = content.favoriteFilm
        selectedFavoriteFilm = content.favoriteFilm
        savedAvatarURL = content.avatarURL
        photoChange = .unchanged
        avatarView.configure(avatarURL: content.avatarURL)
        favoriteFilmView.configure(viewModel: content.favoriteFilm)
        usernameField.configure(text: content.username)
        displayNameField.configure(text: content.displayName)
        bioField.configure(text: content.bio)
        hasChanges = false
        updateControls()
    }

    func setSaving(_ isSaving: Bool) {
        self.isSaving = isSaving
        saveButton.setTitle(isSaving ? nil : Strings.EditProfileScene.saveChanges, for: .normal)
        if isSaving {
            savingIndicator.startAnimating()
        } else {
            savingIndicator.stopAnimating()
        }
        updateControls()
    }

    func setPhotoLoading(_ isLoading: Bool) {
        isPhotoLoading = isLoading
        avatarView.setLoading(isLoading)
        updateControls()
    }

    func setPhoto(jpegData: Data) {
        photoChange = .selected(jpegData: jpegData)
        avatarView.configure(photo: UIImage(data: jpegData))
        evaluateChanges()
    }

    func removePhoto() {
        photoChange = savedAvatarURL == nil ? .unchanged : .removed
        avatarView.configure(photo: nil)
        evaluateChanges()
    }

    // MARK: - Actions

    @objc private func didTapSave() {
        endEditing(true)
        delegate?.didTapSave(
            username: usernameField.currentText(),
            displayName: displayNameField.currentText(),
            bio: bioField.currentText(),
            favoriteFilm: selectedFavoriteFilm,
            photoChange: photoChange
        )
    }

    @objc private func didTapCancel() {
        delegate?.didTapCancel()
    }

    // MARK: - Helpers

    private func makeFieldsContainer() -> UIView {
        let stack = UIStackView(arrangedSubviews: [usernameField, displayNameField, bioField])
        stack.axis = .vertical
        stack.spacing = 20
        return stack
    }

    private func makeButtonsContainer() -> UIView {
        let stack = UIStackView(arrangedSubviews: [saveButton, cancelButton])
        stack.axis = .vertical
        stack.spacing = 12

        constrain(saveButton) { button in
            button.height == 44
        }
        constrain(cancelButton) { button in
            button.height == 44
        }

        return stack
    }

    private func makeSpacer(height: CGFloat) -> UIView {
        let view = UIView()
        constrain(view) { spacer in
            spacer.height == height
        }
        return view
    }

    private func evaluateChanges() {
        let username = usernameField.currentText().trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = displayNameField.currentText().trimmingCharacters(in: .whitespacesAndNewlines)
        let bio = bioField.currentText().trimmingCharacters(in: .whitespacesAndNewlines)
        let savedUsername = savedUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedDisplayName = savedDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedBio = savedBio.trimmingCharacters(in: .whitespacesAndNewlines)
        hasChanges = username != savedUsername
            || displayName != savedDisplayName
            || bio != savedBio
            || selectedFavoriteFilm != savedFavoriteFilm
            || photoChange != .unchanged
        updateControls()
    }

    func setFavoriteFilm(_ favoriteFilm: EditProfileModels.FavoriteFilmViewModel) {
        selectedFavoriteFilm = favoriteFilm
        favoriteFilmView.configure(viewModel: favoriteFilm)
        evaluateChanges()
    }

    private func updateControls() {
        let isSaveEnabled = hasChanges && !isSaving && !isPhotoLoading
        saveButton.isEnabled = isSaveEnabled
        saveButton.alpha = isSaveEnabled || isSaving ? 1 : 0.6
        contentStack.isUserInteractionEnabled = !isSaving
        cancelButton.isEnabled = !isSaving
        avatarView.setChangePhotoEnabled(!isSaving && !isPhotoLoading)
    }
}

// MARK: - EditProfileHeaderViewDelegate

extension EditProfileContentView: EditProfileHeaderViewDelegate {
    func didTapBack() {
        delegate?.didTapBack()
    }
}

// MARK: - EditProfileAvatarViewDelegate

extension EditProfileContentView: EditProfileAvatarViewDelegate {
    func didTapChangePhoto() {
        delegate?.didTapChangePhoto()
    }
}

extension EditProfileContentView: EditProfileFavoriteFilmViewDelegate {
    func didTapChangeFavoriteFilm() {
        delegate?.didTapChangeFavoriteFilm()
    }
}
