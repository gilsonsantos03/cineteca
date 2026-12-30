import UIKit

@MainActor
protocol ProfileRoutingLogic {
    func routeToEditProfile()
    func routeToMovieDetails(movieId: Int)
    func routeToMyReviews()
    func routeToAccount()
    func routeToNotificationSettings()
    func routeToLanguage()
    func routeToLegal()
}

@MainActor
final class ProfileRouter: ProfileRoutingLogic {
    weak var viewController: UIViewController?
    private let movieDetailsBuilder: MovieDetailsBuilding
    private let editProfileBuilder: EditProfileBuilding
    private let myReviewsBuilder: MyReviewsBuilding
    private let accountBuilder: AccountBuilding
    private let notificationSettingsBuilder: NotificationSettingsBuilding
    private let languageBuilder: LanguageBuilding
    private let legalBuilder: LegalBuilding

    init(
        movieDetailsBuilder: MovieDetailsBuilding,
        editProfileBuilder: EditProfileBuilding,
        myReviewsBuilder: MyReviewsBuilding,
        accountBuilder: AccountBuilding,
        notificationSettingsBuilder: NotificationSettingsBuilding,
        languageBuilder: LanguageBuilding,
        legalBuilder: LegalBuilding
    ) {
        self.movieDetailsBuilder = movieDetailsBuilder
        self.editProfileBuilder = editProfileBuilder
        self.myReviewsBuilder = myReviewsBuilder
        self.accountBuilder = accountBuilder
        self.notificationSettingsBuilder = notificationSettingsBuilder
        self.languageBuilder = languageBuilder
        self.legalBuilder = legalBuilder
    }

    func routeToEditProfile() {
        let editProfileViewController = editProfileBuilder.makeEditProfile()
        viewController?.navigationController?.pushViewController(editProfileViewController, animated: true)
    }

    func routeToMovieDetails(movieId: Int) {
        let movieDetailsViewController = movieDetailsBuilder.makeMovieDetails(movieId: movieId)
        viewController?.navigationController?.pushViewController(movieDetailsViewController, animated: true)
    }

    func routeToAccount() {
        let accountViewController = accountBuilder.makeAccount()
        viewController?.navigationController?.pushViewController(accountViewController, animated: true)
    }

    func routeToMyReviews() {
        let myReviewsViewController = myReviewsBuilder.makeMyReviews()
        viewController?.navigationController?.pushViewController(myReviewsViewController, animated: true)
    }

    func routeToNotificationSettings() {
        let settingsViewController = notificationSettingsBuilder.makeNotificationSettings()
        viewController?.navigationController?.pushViewController(settingsViewController, animated: true)
    }

    func routeToLanguage() {
        let languageViewController = languageBuilder.makeLanguage()
        viewController?.navigationController?.pushViewController(languageViewController, animated: true)
    }

    func routeToLegal() {
        let legalViewController = legalBuilder.makeLegal()
        viewController?.navigationController?.pushViewController(legalViewController, animated: true)
    }
}
