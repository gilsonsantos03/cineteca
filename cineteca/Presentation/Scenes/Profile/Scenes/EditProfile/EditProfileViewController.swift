import AVFoundation
import PhotosUI
import UIKit
import UniformTypeIdentifiers

protocol EditProfileDisplayLogic: AnyObject {
    func displayFetchProfile(viewModel: EditProfileModels.FetchProfile.ViewModel)
    func displaySaveProfile(viewModel: EditProfileModels.SaveProfile.ViewModel)
    func displayLoading()
}

final class EditProfileViewController: UIViewController {
    private let customView: EditProfileView
    private let interactor: EditProfileBusinessLogic
    private let router: EditProfileRoutingLogic
    private let authGate: AuthenticationGateProtocol

    init(
        customView: EditProfileView,
        interactor: EditProfileBusinessLogic,
        router: EditProfileRoutingLogic,
        authGate: AuthenticationGateProtocol
    ) {
        self.customView = customView
        self.interactor = interactor
        self.router = router
        self.authGate = authGate
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() {
        view = customView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
        customView.delegate = self
        interactor.fetchProfile(request: .init())
    }
}

// MARK: - EditProfileDisplayLogic

extension EditProfileViewController: EditProfileDisplayLogic {
    func displayLoading() {
        customView.showLoading()
    }

    func displayFetchProfile(viewModel: EditProfileModels.FetchProfile.ViewModel) {
        switch viewModel {
        case let .content(content):
            customView.showContent(content: content)
        case .error:
            customView.showError()
        }
    }

    func displaySaveProfile(viewModel: EditProfileModels.SaveProfile.ViewModel) {
        switch viewModel {
        case .success:
            HapticFeedback.success.play()
            router.routeBack()
        case let .error(error):
            HapticFeedback.error.play()
            customView.showSaveError()
            showAlert(
                title: Strings.EditProfileScene.errorTitle,
                message: saveErrorMessage(error)
            )
        case .photoError:
            HapticFeedback.error.play()
            customView.showSaveError()
            showAlert(
                title: Strings.EditProfileScene.errorTitle,
                message: Strings.EditProfileScene.Photo.uploadErrorMessage
            )
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: Strings.Common.ok, style: .default))
        present(alert, animated: true)
    }
}

// MARK: - EditProfileViewDelegate

extension EditProfileViewController: EditProfileViewDelegate {
    func didTapBack() {
        router.routeBack()
    }

    func didRequestRetry() {
        interactor.fetchProfile(request: .init())
    }

    func didTapCancel() {
        router.routeBack()
    }

    func didTapSave(
        username: String,
        displayName: String,
        bio: String,
        favoriteFilm: EditProfileModels.FavoriteFilmViewModel?,
        photoChange: EditProfileModels.PhotoChange
    ) {
        authGate.performAuthenticated { [weak self] in
            guard let self else { return }
            self.customView.setSaving(true)
            self.interactor.saveProfile(
                request: .init(
                    username: username,
                    displayName: displayName,
                    bio: bio,
                    favoriteFilm: favoriteFilm,
                    photoChange: photoChange
                )
            )
        }
    }

    func didTapChangePhoto() {
        view.endEditing(true)
        let menu = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            menu.addAction(UIAlertAction(title: Strings.EditProfileScene.Photo.take, style: .default) { [weak self] _ in
                self?.openCamera()
            })
        }
        menu.addAction(UIAlertAction(title: Strings.EditProfileScene.Photo.choose, style: .default) { [weak self] _ in
            guard let self else { return }
            router.routeToPhotoLibrary(delegate: self)
        })
        if customView.hasPhoto {
            menu.addAction(UIAlertAction(title: Strings.EditProfileScene.Photo.remove, style: .destructive) { [weak self] _ in
                self?.customView.removePhoto()
            })
        }
        menu.addAction(UIAlertAction(title: Strings.Common.cancel, style: .cancel))
        menu.popoverPresentationController?.sourceView = customView.photoMenuSourceView
        present(menu, animated: true)
    }

    func didTapChangeFavoriteFilm() {
        router.routeToMovieSearch(delegate: self)
    }

    private func saveErrorMessage(_ error: UserProfileError?) -> String {
        switch error {
        case .invalidUsername:
            return Strings.EditProfileScene.invalidUsername
        case .usernameTaken:
            return Strings.EditProfileScene.usernameTaken
        case nil:
            return Strings.EditProfileScene.errorMessage
        }
    }
}

// MARK: - Photo selection

private extension EditProfileViewController {
    func openCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            router.routeToCamera(delegate: self)
        case .notDetermined:
            Task { [weak self] in
                let isGranted = await AVCaptureDevice.requestAccess(for: .video)
                guard isGranted, let self else { return }
                router.routeToCamera(delegate: self)
            }
        default:
            showCameraDenied()
        }
    }

    func showCameraDenied() {
        let alert = UIAlertController(
            title: Strings.EditProfileScene.Photo.cameraDeniedTitle,
            message: Strings.EditProfileScene.Photo.cameraDeniedMessage,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: Strings.Common.cancel, style: .cancel))
        alert.addAction(UIAlertAction(title: Strings.EditProfileScene.Photo.openSettings, style: .default) { [weak self] _ in
            self?.router.routeToSettings()
        })
        present(alert, animated: true)
    }

    func loadPhoto(from provider: NSItemProvider) {
        customView.setPhotoLoading(true)
        _ = provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { [weak self] data, _ in
            let jpegData = data.flatMap { ProfilePhotoEncoder.jpegData(from: $0) }
            Task { @MainActor [weak self] in
                self?.finishPhotoSelection(jpegData: jpegData)
            }
        }
    }

    func loadPhoto(from image: UIImage) {
        customView.setPhotoLoading(true)
        Task { [weak self] in
            let jpegData = await Task.detached {
                ProfilePhotoEncoder.jpegData(from: image)
            }.value
            self?.finishPhotoSelection(jpegData: jpegData)
        }
    }

    func finishPhotoSelection(jpegData: Data?) {
        customView.setPhotoLoading(false)
        guard let jpegData else {
            showAlert(
                title: Strings.EditProfileScene.Photo.loadErrorTitle,
                message: Strings.EditProfileScene.Photo.loadErrorMessage
            )
            return
        }
        customView.setPhoto(jpegData: jpegData)
    }
}

// MARK: - PHPickerViewControllerDelegate

extension EditProfileViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true) { [weak self] in
            guard let provider = results.first?.itemProvider else { return }
            self?.loadPhoto(from: provider)
        }
    }
}

// MARK: - UIImagePickerControllerDelegate

extension EditProfileViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        let image = info[.originalImage] as? UIImage
        picker.dismiss(animated: true) { [weak self] in
            guard let image else { return }
            self?.loadPhoto(from: image)
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

// MARK: - SearchSelectionDelegate

extension EditProfileViewController: SearchSelectionDelegate {
    func didSelectMovie(movieId: Int, title: String, backdropURL: URL?) {
        customView.setFavoriteFilm(
            EditProfileModels.FavoriteFilmViewModel(
                movieId: movieId,
                title: title,
                backdropURL: backdropURL
            )
        )
    }
}
