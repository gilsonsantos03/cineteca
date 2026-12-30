import Foundation
import UserNotifications

@MainActor
final class ReleaseNotificationScheduler: ReleaseNotificationSchedulerProtocol {
    private static let identifierPrefix = "movie-release-"
    private nonisolated static let movieIDKey = "movieId"
    private static let deliveryHour = 10
    private static let maximumScheduled = 60

    private let center = UNUserNotificationCenter.current()
    private let calendar = Calendar(identifier: .gregorian)

    nonisolated static func movieID(from response: UNNotificationResponse) -> Int? {
        response.notification.request.content.userInfo[movieIDKey] as? Int
    }

    func isAuthorized() async -> Bool {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            true
        default:
            false
        }
    }

    func isDenied() async -> Bool {
        await center.notificationSettings().authorizationStatus == .denied
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func replaceScheduled(with releases: [MovieRelease]) async {
        let requests = releases.compactMap(makeRequest).prefix(Self.maximumScheduled)
        let identifiers = Set(requests.map(\.identifier))
        let staleIdentifiers = await scheduledIdentifiers().filter { !identifiers.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: staleIdentifiers)

        for request in requests {
            try? await center.add(request)
        }
    }

    func removeScheduled() async {
        center.removePendingNotificationRequests(withIdentifiers: await scheduledIdentifiers())
    }

    func removeDelivered() async {
        let identifiers = await center.deliveredNotifications()
            .map(\.request.identifier)
            .filter { $0.hasPrefix(Self.identifierPrefix) }
        center.removeDeliveredNotifications(withIdentifiers: identifiers)
    }

    private func scheduledIdentifiers() async -> [String] {
        await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(Self.identifierPrefix) }
    }

    private func makeRequest(for release: MovieRelease) -> UNNotificationRequest? {
        var components = calendar.dateComponents([.year, .month, .day], from: release.releaseDate)
        components.calendar = calendar
        components.hour = Self.deliveryHour
        guard let deliveryDate = calendar.date(from: components), deliveryDate > Date() else { return nil }

        let content = UNMutableNotificationContent()
        content.title = Strings.PremieresScene.Push.title
        content.body = String(format: Strings.PremieresScene.Push.bodyFormat, release.title)
        content.sound = .default
        content.userInfo = [Self.movieIDKey: release.movieId]

        return UNNotificationRequest(
            identifier: Self.identifierPrefix + String(release.movieId),
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        )
    }
}
