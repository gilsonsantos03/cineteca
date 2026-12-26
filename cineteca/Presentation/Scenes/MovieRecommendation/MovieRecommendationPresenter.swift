import Foundation

final class MovieRecommendationPresenter: MovieRecommendationPresentationLogic {
    weak var view: MovieRecommendationDisplayLogic?

    private let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()

    func presentLoading() {
        view?.displayLoading()
    }

    func presentGenerate(response: MovieRecommendationModels.Generate.Response) {
        switch response {
        case let .content(recommendation, movie):
            view?.displayGenerate(
                viewModel: .content(
                    MovieRecommendationModels.Generate.ResultViewModel(
                        movieID: movie.id,
                        title: movie.title,
                        year: movie.releaseYear,
                        rating: String(format: "%.1f", movie.rating),
                        posterURL: movie.posterURL,
                        explanation: recommendation.explanation
                    )
                )
            )
        case let .error(error):
            let message: String
            switch error {
            case .invalidInput:
                message = Strings.MovieRecommendationScene.invalidInput
            case let .dailyLimitReached(retryAt):
                message = retryAt.map {
                    Strings.MovieRecommendationScene.dailyLimit(renewalTime: timeFormatter.string(from: $0))
                } ?? Strings.MovieRecommendationScene.dailyLimitWithoutTime
            case .unavailable:
                message = Strings.MovieRecommendationScene.errorMessage
            }
            view?.displayGenerate(viewModel: .error(message))
        }
    }
}
