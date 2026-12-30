import Foundation

actor ReleaseNotificationRepository: ReleaseNotificationRepositoryProtocol {
    private struct State: Codable {
        var isEnabled = false
        var releases: [MovieRelease] = []
        var readMovieIDs: Set<Int> = []
    }

    private struct CheckedDate {
        let releaseDate: Date?
        let checkedAt: Date
    }

    private static let retentionInDays = 15
    private static let checkedDateLifetime: TimeInterval = 6 * 60 * 60
    private static let maximumConcurrentRequests = 6
    private static let stateKeyPrefix = "release_notifications_"
    private static let scheduledUserKey = "release_notifications_scheduled_user"

    private let activityRepository: MovieActivityRepositoryProtocol
    private let movieRepository: MovieRepositoryProtocol
    private let scheduler: ReleaseNotificationSchedulerProtocol
    private let defaults: UserDefaults
    private let currentUserID: @Sendable () -> String?
    private let now: @Sendable () -> Date
    private let calendar = Calendar(identifier: .gregorian)

    private var checkedDates: [Int: CheckedDate] = [:]
    private var runningSync: Task<Void, Never>?
    private var queuedSync: Task<Void, Never>?

    init(
        activityRepository: MovieActivityRepositoryProtocol,
        movieRepository: MovieRepositoryProtocol,
        scheduler: ReleaseNotificationSchedulerProtocol,
        defaults: UserDefaults = .standard,
        currentUserID: @escaping @Sendable () -> String?,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.activityRepository = activityRepository
        self.movieRepository = movieRepository
        self.scheduler = scheduler
        self.defaults = defaults
        self.currentUserID = currentUserID
        self.now = now
    }

    // MARK: - Notices

    func fetchNotices() -> [MovieReleaseNotice] {
        guard let userID = currentUserID() else { return [] }
        let state = loadState(for: userID)
        return releasedMovies(in: state)
            .sorted { $0.releaseDate > $1.releaseDate }
            .map { MovieReleaseNotice(release: $0, isRead: state.readMovieIDs.contains($0.movieId)) }
    }

    func fetchUpcomingReleases() -> [MovieRelease] {
        guard let userID = currentUserID() else { return [] }
        return loadState(for: userID).releases
            .filter { !isReleased($0) }
            .sorted { $0.releaseDate < $1.releaseDate }
    }

    func hasUnreadNotices() -> Bool {
        fetchNotices().contains { !$0.isRead }
    }

    func markAllAsRead() async {
        await markAsRead(fetchNotices().map(\.release.movieId))
        await scheduler.removeDelivered()
    }

    func markAsRead(movieId: Int) async {
        await markAsRead([movieId])
    }

    private func markAsRead(_ movieIDs: [Int]) async {
        guard let userID = currentUserID() else { return }
        var state = loadState(for: userID)
        let updatedIDs = state.readMovieIDs.union(movieIDs)
        guard updatedIDs != state.readMovieIDs else { return }
        state.readMovieIDs = updatedIDs
        save(state, for: userID)
        await postNoticesDidChange()
    }

    // MARK: - Preference

    func fetchPreference() async -> ReleaseNotificationPreference {
        guard await !scheduler.isDenied() else { return .denied }
        guard let userID = currentUserID(), loadState(for: userID).isEnabled else { return .disabled }
        return await scheduler.isAuthorized() ? .enabled : .disabled
    }

    func setEnabled(_ isEnabled: Bool) async -> ReleaseNotificationPreference {
        guard let userID = currentUserID() else { return .disabled }
        if isEnabled {
            _ = await scheduler.requestAuthorization()
        }
        guard currentUserID() == userID else { return .disabled }

        var state = loadState(for: userID)
        state.isEnabled = isEnabled
        save(state, for: userID)
        await updateSchedule(for: userID)
        Task { await synchronize() }
        return await fetchPreference()
    }

    // MARK: - Synchronization

    func synchronize() async {
        if let queuedSync {
            await queuedSync.value
            return
        }
        let previousSync = runningSync
        let task = Task {
            await previousSync?.value
            await runQueuedSync()
        }
        queuedSync = task
        await task.value
    }

    func deleteData(for userID: String) async {
        await runningSync?.value
        defaults.removeObject(forKey: Self.stateKeyPrefix + userID)
        await scheduler.removeScheduled()
        await scheduler.removeDelivered()
        await postNoticesDidChange()
    }

    private func runQueuedSync() async {
        runningSync = queuedSync
        queuedSync = nil
        await performSync()
    }

    private func performSync() async {
        let userID = currentUserID()
        if defaults.string(forKey: Self.scheduledUserKey) != userID {
            await scheduler.removeScheduled()
            await scheduler.removeDelivered()
            defaults.set(userID, forKey: Self.scheduledUserKey)
        }
        guard let userID else {
            await postNoticesDidChange()
            return
        }

        guard let activities = try? await activityRepository.fetchActivities() else {
            await updateSchedule(for: userID)
            return
        }
        let trackedReleases = loadState(for: userID).releases
        let releases = await updatedReleases(
            watchlist: activities.filter(\.isInWatchlist).map(\.metadata),
            trackedReleases: trackedReleases
        )
        guard currentUserID() == userID else { return }

        var state = loadState(for: userID)
        state.releases = releases
        state.readMovieIDs.formIntersection(releasedMovies(in: state).map(\.movieId))
        save(state, for: userID)
        await updateSchedule(for: userID)
        await postNoticesDidChange()
    }

    private func updatedReleases(
        watchlist: [MovieActivityMetadata],
        trackedReleases: [MovieRelease]
    ) async -> [MovieRelease] {
        let trackedByID = Dictionary(trackedReleases.map { ($0.movieId, $0) }) { first, _ in first }
        let watchlistIDs = Set(watchlist.map(\.movieId))
        let candidates = watchlist.filter { trackedByID[$0.movieId] != nil || mayBeUpcoming($0) }
        await refreshCheckedDates(for: candidates.map(\.movieId))

        let watchlistReleases = candidates.compactMap { metadata in
            updatedRelease(for: metadata, tracked: trackedByID[metadata.movieId])
        }
        let removedReleases = trackedReleases.filter {
            !watchlistIDs.contains($0.movieId) && isReleased($0)
        }
        return (watchlistReleases + removedReleases).filter { !isExpired($0) }
    }

    private func updatedRelease(
        for metadata: MovieActivityMetadata,
        tracked: MovieRelease?
    ) -> MovieRelease? {
        guard let checkedDate = checkedDates[metadata.movieId] else { return tracked }
        guard let releaseDate = checkedDate.releaseDate else {
            return tracked.flatMap { isReleased($0) ? $0 : nil }
        }
        let release = MovieRelease(
            movieId: metadata.movieId,
            title: metadata.title,
            posterURL: metadata.posterURL,
            releaseDate: releaseDate
        )
        return tracked != nil || !isReleased(release) ? release : nil
    }

    private func refreshCheckedDates(for movieIDs: [Int]) async {
        let outdatedIDs = movieIDs.filter { movieID in
            guard let checkedDate = checkedDates[movieID] else { return true }
            return now().timeIntervalSince(checkedDate.checkedAt) > Self.checkedDateLifetime
        }
        let repository = movieRepository

        for start in stride(from: 0, to: outdatedIDs.count, by: Self.maximumConcurrentRequests) {
            let end = min(start + Self.maximumConcurrentRequests, outdatedIDs.count)
            await withTaskGroup(of: (Int, Result<Date?, Error>).self) { group in
                for movieID in outdatedIDs[start..<end] {
                    group.addTask {
                        do {
                            return (movieID, .success(try await repository.fetchReleaseDate(for: movieID)))
                        } catch {
                            return (movieID, .failure(error))
                        }
                    }
                }
                for await (movieID, result) in group {
                    guard case let .success(releaseDate) = result else { continue }
                    checkedDates[movieID] = CheckedDate(releaseDate: releaseDate, checkedAt: now())
                }
            }
        }
    }

    private func updateSchedule(for userID: String) async {
        let isAuthorized = await scheduler.isAuthorized()
        guard currentUserID() == userID else { return }
        let state = loadState(for: userID)
        guard state.isEnabled, isAuthorized else {
            await scheduler.removeScheduled()
            return
        }
        await scheduler.replaceScheduled(
            with: state.releases
                .filter { $0.releaseDate >= today }
                .sorted { $0.releaseDate < $1.releaseDate }
        )
    }

    // MARK: - Dates

    private var today: Date {
        calendar.startOfDay(for: now())
    }

    private func isReleased(_ release: MovieRelease) -> Bool {
        release.releaseDate <= today
    }

    private func isExpired(_ release: MovieRelease) -> Bool {
        guard let limit = calendar.date(byAdding: .day, value: -Self.retentionInDays, to: today) else {
            return false
        }
        return release.releaseDate < limit
    }

    private func releasedMovies(in state: State) -> [MovieRelease] {
        state.releases.filter { isReleased($0) && !isExpired($0) }
    }

    private func mayBeUpcoming(_ metadata: MovieActivityMetadata) -> Bool {
        guard let releaseYear = metadata.releaseYear.flatMap(Int.init) else { return true }
        return releaseYear >= calendar.component(.year, from: now()) - 1
    }

    // MARK: - Persistence

    private func loadState(for userID: String) -> State {
        guard
            let data = defaults.data(forKey: Self.stateKeyPrefix + userID),
            let state = try? JSONDecoder().decode(State.self, from: data)
        else {
            return State()
        }
        return state
    }

    private func save(_ state: State, for userID: String) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.stateKeyPrefix + userID)
    }

    private func postNoticesDidChange() async {
        await MainActor.run {
            NotificationCenter.default.post(name: .releaseNoticesDidChange, object: nil)
        }
    }
}
