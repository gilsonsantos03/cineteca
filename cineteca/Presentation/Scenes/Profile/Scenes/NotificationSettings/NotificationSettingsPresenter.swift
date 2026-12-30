import Foundation

protocol NotificationSettingsPresentationLogic {
    func presentFetchSettings(response: NotificationSettingsModels.FetchSettings.Response)
}

final class NotificationSettingsPresenter {
    weak var view: NotificationSettingsDisplayLogic?
}

extension NotificationSettingsPresenter: NotificationSettingsPresentationLogic {
    func presentFetchSettings(response: NotificationSettingsModels.FetchSettings.Response) {
        view?.displayFetchSettings(
            viewModel: .init(
                isReleaseEnabled: response.preference == .enabled,
                isPermissionDenied: response.preference == .denied
            )
        )
    }
}
