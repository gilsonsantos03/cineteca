import Foundation

protocol NotificationSettingsBusinessLogic {
    func fetchSettings(request: NotificationSettingsModels.FetchSettings.Request)
    func updateRelease(request: NotificationSettingsModels.UpdateRelease.Request)
}

final class NotificationSettingsInteractor {
    private let presenter: NotificationSettingsPresentationLogic
    private let notificationRepository: ReleaseNotificationRepositoryProtocol

    init(
        presenter: NotificationSettingsPresentationLogic,
        notificationRepository: ReleaseNotificationRepositoryProtocol
    ) {
        self.presenter = presenter
        self.notificationRepository = notificationRepository
    }
}

extension NotificationSettingsInteractor: NotificationSettingsBusinessLogic {
    func fetchSettings(request: NotificationSettingsModels.FetchSettings.Request) {
        Task {
            let preference = await notificationRepository.fetchPreference()
            await present(preference)
        }
    }

    func updateRelease(request: NotificationSettingsModels.UpdateRelease.Request) {
        Task {
            let preference = await notificationRepository.setEnabled(request.isEnabled)
            await present(preference)
        }
    }

    @MainActor
    private func present(_ preference: ReleaseNotificationPreference) {
        presenter.presentFetchSettings(response: .init(preference: preference))
    }
}
