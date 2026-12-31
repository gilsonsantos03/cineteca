import Foundation

enum EditProfileModels {
    enum FetchProfile {
        struct Request {}

        enum Response {
            case content(User)
            case error
        }

        enum ViewModel {
            case content(Content)
            case error

            struct Content {
                let username: String
                let displayName: String
                let bio: String
                let favoriteFilm: FavoriteFilmViewModel?
                let avatarURL: URL?
            }
        }
    }

    enum SaveProfile {
        struct Request {
            let username: String
            let displayName: String
            let bio: String
            let favoriteFilm: FavoriteFilmViewModel?
            let photoChange: PhotoChange
        }

        enum Response {
            case success
            case photoError
            case error(UserProfileError?)
        }

        enum ViewModel {
            case success
            case photoError
            case error(UserProfileError?)
        }
    }

    enum PhotoChange: Equatable {
        case unchanged
        case selected(jpegData: Data)
        case removed
    }

    struct FavoriteFilmViewModel: Equatable {
        let movieId: Int
        let title: String
        let backdropURL: URL?
    }
}
