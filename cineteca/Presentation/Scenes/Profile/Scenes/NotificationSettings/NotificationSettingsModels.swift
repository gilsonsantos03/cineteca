import Foundation

enum NotificationSettingsModels {
    enum FetchSettings {
        struct Request {}

        struct Response {
            let preference: ReleaseNotificationPreference
        }

        struct ViewModel {
            let isReleaseEnabled: Bool
            let isPermissionDenied: Bool
        }
    }

    enum UpdateRelease {
        struct Request {
            let isEnabled: Bool
        }
    }
}
