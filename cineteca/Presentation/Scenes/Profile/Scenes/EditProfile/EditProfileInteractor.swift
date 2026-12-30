import Foundation

protocol EditProfileBusinessLogic {
    func fetchProfile(request: EditProfileModels.FetchProfile.Request)
    func saveProfile(request: EditProfileModels.SaveProfile.Request)
}

final class EditProfileInteractor {
    private let presenter: EditProfilePresentationLogic
    private let userRepository: UserRepositoryProtocol

    init(presenter: EditProfilePresentationLogic, userRepository: UserRepositoryProtocol) {
        self.presenter = presenter
        self.userRepository = userRepository
    }
}

extension EditProfileInteractor: EditProfileBusinessLogic {
    func fetchProfile(request: EditProfileModels.FetchProfile.Request) {
        if let cachedUser = userRepository.cachedCurrentUser() {
            presenter.presentFetchProfile(response: .content(cachedUser))
            return
        }

        presenter.presentLoading()
        Task {
            let response: EditProfileModels.FetchProfile.Response
            do {
                let user = try await userRepository.fetchCurrentUser()
                response = .content(user)
            } catch {
                response = .error
            }
            await MainActor.run {
                presenter.presentFetchProfile(response: response)
            }
        }
    }

    func saveProfile(request: EditProfileModels.SaveProfile.Request) {
        Task {
            let response: EditProfileModels.SaveProfile.Response
            do {
                _ = try await userRepository.updateProfile(
                    UserProfileUpdate(
                        username: request.username.trimmingCharacters(in: .whitespacesAndNewlines),
                        displayName: request.displayName.trimmingCharacters(in: .whitespacesAndNewlines),
                        bio: request.bio.trimmingCharacters(in: .whitespacesAndNewlines),
                        favoriteFilm: request.favoriteFilm.map {
                            UserFavoriteFilm(
                                movieId: $0.movieId,
                                title: $0.title,
                                backdropURL: $0.backdropURL
                            )
                        }
                    )
                )
                response = .success
            } catch let error as UserProfileError {
                response = .error(error)
            } catch {
                response = .error(nil)
            }
            await MainActor.run {
                presenter.presentSaveProfile(response: response)
            }
        }
    }

}
