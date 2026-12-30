import FirebaseAppCheck
import UIKit
import UserNotifications

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    weak var window: UIWindow?
    var dependencies: AppDependencies?
    private var pendingMovieID: Int?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        AppCheck.setAppCheckProviderFactory(FirebaseAppCheckProviderFactory())
        guard FirebaseConfiguration.configureIfPossible() else {
            return false
        }
        let dependencies = AppDependencies()
        self.dependencies = dependencies
        UNUserNotificationCenter.current().delegate = self

        let selectedLanguage = dependencies.languageRepository.fetchSelectedLanguage()
        LanguageManager.bootstrap(selectedLanguage: selectedLanguage)
        return true
    }

    func reloadApplication(selectingTabIndex: Int? = nil) {
        guard let window, let dependencies else { return }

        let selectedLanguage = dependencies.languageRepository.fetchSelectedLanguage()
        LanguageManager.bootstrap(selectedLanguage: selectedLanguage)

        let rootViewController = dependencies.makeRootViewController()
        window.rootViewController = rootViewController

        if let selectingTabIndex,
           let tabBarController = rootViewController as? UITabBarController {
            tabBarController.selectedIndex = selectingTabIndex
        }
        synchronizeReleaseNotifications()
    }

    func synchronizeReleaseNotifications() {
        guard let repository = dependencies?.releaseNotificationRepository else { return }
        Task { await repository.synchronize() }
    }

    func openPendingMovieIfNeeded() {
        guard let movieID = pendingMovieID,
              let dependencies,
              let tabBarController = window?.rootViewController as? UITabBarController,
              let navigationController = tabBarController.selectedViewController as? UINavigationController
        else { return }

        pendingMovieID = nil
        tabBarController.dismiss(animated: false)
        navigationController.pushViewController(
            dependencies.makeMovieDetails(movieId: movieID),
            animated: false
        )
        Task { await dependencies.releaseNotificationRepository.markAsRead(movieId: movieID) }
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension AppDelegate: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let movieID = ReleaseNotificationScheduler.movieID(from: response)
        DispatchQueue.main.async {
            self.pendingMovieID = movieID
            self.openPendingMovieIfNeeded()
            completionHandler()
        }
    }
}
