import Foundation

protocol EditProfilePresentationLogic {
    func presentFetchProfile(response: EditProfileModels.FetchProfile.Response)
    func presentSaveProfile(response: EditProfileModels.SaveProfile.Response)
    func presentLoading()
}

final class EditProfilePresenter {
    weak var view: EditProfileDisplayLogic?
}

extension EditProfilePresenter: EditProfilePresentationLogic {
    func presentFetchProfile(response: EditProfileModels.FetchProfile.Response) {
        switch response {
        case .content(let user):
            view?.displayFetchProfile(viewModel: .content(
                EditProfileModels.FetchProfile.ViewModel.Content(
                    username: UsernamePolicy.normalized(user.username),
                    displayName: user.displayName,
                    bio: user.bio,
                    favoriteFilm: user.favoriteFilm.map {
                        EditProfileModels.FavoriteFilmViewModel(
                            movieId: $0.movieId,
                            title: $0.title,
                            backdropURL: $0.backdropURL
                        )
                    },
                    avatarURL: user.avatarURL
                )
            ))
        case .error:
            view?.displayFetchProfile(viewModel: .error)
        }
    }

    func presentSaveProfile(response: EditProfileModels.SaveProfile.Response) {
        switch response {
        case .success:
            view?.displaySaveProfile(viewModel: .success)
        case .photoError:
            view?.displaySaveProfile(viewModel: .photoError)
        case let .error(error):
            view?.displaySaveProfile(viewModel: .error(error))
        }
    }

    func presentLoading() {
        view?.displayLoading()
    }
}
