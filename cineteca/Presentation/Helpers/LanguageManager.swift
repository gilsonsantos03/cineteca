import Foundation

enum LanguageManager {
    static var localizedBundle: Bundle = .main
    static var locale: Locale = .current

    static func bootstrap(selectedLanguage: AppLanguage) {
        localizedBundle = AppLanguage.bundle(for: selectedLanguage)
        locale = Locale(identifier: selectedLanguage.localeIdentifier)
    }

    static func apply(_ language: AppLanguage) {
        localizedBundle = AppLanguage.bundle(for: language)
        locale = Locale(identifier: language.localeIdentifier)
    }
}
