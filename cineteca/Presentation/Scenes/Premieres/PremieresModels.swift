import Foundation

enum PremieresModels {
    enum Tab: Int, CaseIterable {
        case calendar
        case watchlist
    }

    enum SelectInitialTab {
        struct Request {}

        struct Response {
            let hasUnreadNotices: Bool
        }

        struct ViewModel {
            let tab: Tab
        }
    }

    enum FetchCalendar {
        struct Request {
            let month: Date
        }

        enum Response {
            case content(movies: [Movie], watchlistMovieIDs: Set<Int>)
            case error
        }

        enum ViewModel {
            case content([CalendarDayViewModel])
            case error
        }
    }

    enum FetchPremieres {
        struct Request {}

        struct Response {
            let notices: [MovieReleaseNotice]
            let upcomingReleases: [MovieRelease]
            let preference: ReleaseNotificationPreference
        }

        struct ViewModel {
            let premieres: [PremiereViewModel]
            let upcomingReleases: [PremiereViewModel]
            let isActivationVisible: Bool
        }
    }

    struct CalendarDayViewModel {
        let date: Date
        let title: String
        let hasWatchlistMovie: Bool
        let premieres: [PremiereViewModel]
    }

    struct PremiereViewModel {
        let movieId: Int
        let title: String
        let message: String
        let posterURL: URL?
        let isUnread: Bool
        let isInWatchlist: Bool
    }
}
