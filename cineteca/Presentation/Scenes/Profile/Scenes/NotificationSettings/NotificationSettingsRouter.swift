import UIKit

@MainActor
protocol NotificationSettingsRoutingLogic {
    func routeBack()
    func routeToSystemSettings()
}

@MainActor
final class NotificationSettingsRouter {
    weak var viewController: UIViewController?
}

extension NotificationSettingsRouter: NotificationSettingsRoutingLogic {
    func routeBack() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func routeToSystemSettings() {
        guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
