import Foundation

struct SearchFilters: Equatable, Sendable {
    static let minYear = 1990
    static var maxYear: Int {
        Calendar.current.component(.year, from: Date()) + 2
    }

    var selectedGenreIds: Set<Int> = []
    var yearFrom: Int
    var yearTo: Int
    var minRating: Int
    var languageCode: String?

    init(
        selectedGenreIds: Set<Int> = [],
        yearFrom: Int = Self.minYear,
        yearTo: Int = Self.maxYear,
        minRating: Int = 0,
        languageCode: String? = nil
    ) {
        self.selectedGenreIds = selectedGenreIds
        self.yearFrom = yearFrom
        self.yearTo = yearTo
        self.minRating = minRating
        self.languageCode = languageCode
    }

    var hasActiveFilters: Bool {
        !selectedGenreIds.isEmpty
            || yearFrom != Self.minYear
            || yearTo != Self.maxYear
            || minRating > 0
            || languageCode != nil
    }
}
