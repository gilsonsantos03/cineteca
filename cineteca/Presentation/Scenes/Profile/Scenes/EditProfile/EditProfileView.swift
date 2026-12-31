import UIKit
import Cartography

protocol EditProfileViewDelegate: AnyObject {
    func didTapBack()
    func didRequestRetry()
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

final class EditProfileView: UIView {

    // MARK: - Properties

    weak var delegate: EditProfileViewDelegate?

    var hasPhoto: Bool { contentView.hasPhoto }
    var photoMenuSourceView: UIView { contentView.photoMenuSourceView }

    // MARK: - UI Components

    private lazy var contentView = EditProfileContentView()
    private lazy var errorView = BackNavigationErrorView()

    private lazy var loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.color = .accentYellow
        indicator.hidesWhenStopped = true
        return indicator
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
        contentView.delegate = self
        errorView.delegate = self
        errorView.configure(
            viewModel: .init(
                navigationTitle: Strings.EditProfileScene.title,
                errorTitle: Strings.EditProfileScene.loadErrorTitle
            )
        )
        errorView.isHidden = true
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(contentView)
        addSubview(loadingIndicator)
        addSubview(errorView)
    }

    private func setupConstraints() {
        constrainContentView()
        constrainLoadingIndicator()
        constrainErrorView()
    }

    private func constrainContentView() {
        constrain(contentView, self) { view, superview in
            view.edges == superview.edges
        }
    }

    private func constrainLoadingIndicator() {
        constrain(loadingIndicator, self) { indicator, superview in
            indicator.centerX == superview.centerX
            indicator.centerY == superview.centerY
        }
    }

    private func constrainErrorView() {
        constrain(errorView, self) { error, superview in
            error.edges == superview.edges
        }
    }

    // MARK: - Public API

    func showLoading() {
        contentView.isHidden = true
        errorView.isHidden = true
        loadingIndicator.startAnimating()
    }

    func showContent(content: EditProfileModels.FetchProfile.ViewModel.Content) {
        loadingIndicator.stopAnimating()
        errorView.isHidden = true
        contentView.configure(content: content)
        contentView.isHidden = false
    }

    func showError() {
        loadingIndicator.stopAnimating()
        contentView.isHidden = true
        errorView.isHidden = false
    }

    func showSaveError() {
        contentView.setSaving(false)
    }

    func setSaving(_ isSaving: Bool) {
        contentView.setSaving(isSaving)
    }

    func setPhotoLoading(_ isLoading: Bool) {
        contentView.setPhotoLoading(isLoading)
    }

    func setPhoto(jpegData: Data) {
        contentView.setPhoto(jpegData: jpegData)
    }

    func removePhoto() {
        contentView.removePhoto()
    }
}

// MARK: - BackNavigationErrorViewDelegate

extension EditProfileView: BackNavigationErrorViewDelegate {
    func didRequestRetry() {
        delegate?.didRequestRetry()
    }
}

// MARK: - EditProfileContentViewDelegate

extension EditProfileView: EditProfileContentViewDelegate {
    func didTapBack() {
        delegate?.didTapBack()
    }

    func didTapCancel() {
        delegate?.didTapCancel()
    }

    func didTapSave(
        username: String,
        displayName: String,
        bio: String,
        favoriteFilm: EditProfileModels.FavoriteFilmViewModel?,
        photoChange: EditProfileModels.PhotoChange
    ) {
        delegate?.didTapSave(
            username: username,
            displayName: displayName,
            bio: bio,
            favoriteFilm: favoriteFilm,
            photoChange: photoChange
        )
    }

    func didTapChangePhoto() {
        delegate?.didTapChangePhoto()
    }

    func didTapChangeFavoriteFilm() {
        delegate?.didTapChangeFavoriteFilm()
    }

    func setFavoriteFilm(_ favoriteFilm: EditProfileModels.FavoriteFilmViewModel) {
        contentView.setFavoriteFilm(favoriteFilm)
    }

}
