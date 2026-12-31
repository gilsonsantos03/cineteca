import PhotosUI
import UIKit

@MainActor
protocol EditProfileRoutingLogic {
    func routeBack()
    func routeToMovieSearch(delegate: SearchSelectionDelegate)
    func routeToCamera(delegate: UIImagePickerControllerDelegate & UINavigationControllerDelegate)
    func routeToPhotoLibrary(delegate: PHPickerViewControllerDelegate)
    func routeToSettings()
}

@MainActor
final class EditProfileRouter {
    weak var viewController: UIViewController?
    private let searchBuilder: SearchBuilding

    init(searchBuilder: SearchBuilding) {
        self.searchBuilder = searchBuilder
    }
}

extension EditProfileRouter: EditProfileRoutingLogic {
    func routeBack() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func routeToMovieSearch(delegate: SearchSelectionDelegate) {
        let searchViewController = searchBuilder.makeSearch(
            selectionBehavior: .selectMovie,
            selectionDelegate: delegate
        )
        let navigationController = UINavigationController(rootViewController: searchViewController)
        navigationController.modalPresentationStyle = .pageSheet
        if let sheet = navigationController.sheetPresentationController {
            sheet.detents = [.large()]
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = 20
        }
        viewController?.present(navigationController, animated: true)
    }

    func routeToCamera(delegate: UIImagePickerControllerDelegate & UINavigationControllerDelegate) {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        if UIImagePickerController.isCameraDeviceAvailable(.front) {
            picker.cameraDevice = .front
        }
        picker.delegate = delegate
        viewController?.present(picker, animated: true)
    }

    func routeToPhotoLibrary(delegate: PHPickerViewControllerDelegate) {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = delegate
        viewController?.present(picker, animated: true)
    }

    func routeToSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
