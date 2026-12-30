import Foundation

protocol ReleaseNotificationRepositoryProtocol: Sendable {
    func fetchNotices() async -> [MovieReleaseNotice]
    func fetchUpcomingReleases() async -> [MovieRelease]
    func hasUnreadNotices() async -> Bool
    func markAllAsRead() async
    func markAsRead(movieId: Int) async
    func fetchPreference() async -> ReleaseNotificationPreference
    func setEnabled(_ isEnabled: Bool) async -> ReleaseNotificationPreference
    func synchronize() async
    func deleteData(for userID: String) async
}

protocol ReleaseNotificationSchedulerProtocol: Sendable {
    func isAuthorized() async -> Bool
    func isDenied() async -> Bool
    func requestAuthorization() async -> Bool
    func replaceScheduled(with releases: [MovieRelease]) async
    func removeScheduled() async
    func removeDelivered() async
}

extension Notification.Name {
    static let releaseNoticesDidChange = Notification.Name("ReleaseNotifications.noticesDidChange")
}
