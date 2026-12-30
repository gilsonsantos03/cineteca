import Foundation

enum PremieresModels {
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

    struct PremiereViewModel {
        let movieId: Int
        let title: String
        let message: String
        let posterURL: URL?
        let isUnread: Bool
    }
}
