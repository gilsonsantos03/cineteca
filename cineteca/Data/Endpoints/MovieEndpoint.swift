import Foundation

enum MovieEndpoint: URLRequestBuilder, Sendable {
    case nowPlaying(page: Int)
    case upcoming(page: Int, region: String, today: Date)
    case releases(page: Int, region: String, from: Date, to: Date)
    case trending(page: Int)
    case topRated(page: Int)
    case featured(page: Int)
    case search(query: String)
    case discover(filters: SearchFilters, query: String?)
    case details(movieId: Int)
    case credits(movieId: Int)
    case videos(movieId: Int)
    case similar(movieId: Int)
    case watchProviders(movieId: Int)
    case releaseDates(movieId: Int)

    var path: String {
        switch self {
        case .nowPlaying: return "/movie/now_playing"
        case .trending: return "/trending/movie/week"
        case .topRated: return "/movie/top_rated"
        case .featured: return "/movie/popular"
        case .search: return "/search/movie"
        case .discover, .upcoming, .releases: return "/discover/movie"
        case let .details(movieId): return "/movie/\(movieId)"
        case let .credits(movieId): return "/movie/\(movieId)/credits"
        case let .videos(movieId): return "/movie/\(movieId)/videos"
        case let .similar(movieId): return "/movie/\(movieId)/similar"
        case let .watchProviders(movieId): return "/movie/\(movieId)/watch/providers"
        case let .releaseDates(movieId): return "/movie/\(movieId)/release_dates"
        }
    }

    var method: HTTPMethod { .get }

    var queryItems: [URLQueryItem] {
        switch self {
        case .similar:
            return [URLQueryItem(name: "page", value: "1")]
        case let .nowPlaying(page),
             let .trending(page),
             let .topRated(page),
             let .featured(page):
            return [URLQueryItem(name: "page", value: String(page))]
        case let .upcoming(page, region, today):
            return upcomingQueryItems(page: page, region: region, today: today)
        case let .releases(page, region, from, to):
            return releasesQueryItems(page: page, region: region, from: from, to: to)
        case let .search(query):
            return [
                URLQueryItem(name: "query", value: query),
                URLQueryItem(name: "page", value: "1")
            ]
        case let .discover(filters, query):
            return discoverQueryItems(filters: filters, query: query)
        case .videos, .details, .credits, .watchProviders, .releaseDates:
            return []
        }
    }

    private func upcomingQueryItems(page: Int, region: String, today: Date) -> [URLQueryItem] {
        let calendar = Calendar(identifier: .gregorian)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        return theatricalQueryItems(page: page, region: region, from: tomorrow, originallyReleasedNear: today)
    }

    private func releasesQueryItems(page: Int, region: String, from: Date, to: Date) -> [URLQueryItem] {
        theatricalQueryItems(page: page, region: region, from: from, originallyReleasedNear: from)
            + [URLQueryItem(name: "release_date.lte", value: TMDBDate.string(from: to))]
    }

    private func theatricalQueryItems(
        page: Int,
        region: String,
        from: Date,
        originallyReleasedNear referenceDate: Date
    ) -> [URLQueryItem] {
        let calendar = Calendar(identifier: .gregorian)
        let oldestOriginalRelease = calendar.date(byAdding: .year, value: -1, to: referenceDate) ?? referenceDate

        return [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "region", value: region),
            URLQueryItem(name: "with_release_type", value: "2|3"),
            URLQueryItem(name: "release_date.gte", value: TMDBDate.string(from: from)),
            URLQueryItem(name: "primary_release_date.gte", value: TMDBDate.string(from: oldestOriginalRelease)),
            URLQueryItem(name: "sort_by", value: "popularity.desc")
        ]
    }

    private func discoverQueryItems(filters: SearchFilters, query: String?) -> [URLQueryItem] {
        var items = [URLQueryItem(name: "page", value: "1")]

        if !filters.selectedGenreIds.isEmpty {
            let genreValue = filters.selectedGenreIds.map(String.init).sorted().joined(separator: ",")
            items.append(URLQueryItem(name: "with_genres", value: genreValue))
        }

        items.append(URLQueryItem(name: "primary_release_date.gte", value: "\(filters.yearFrom)-01-01"))
        items.append(URLQueryItem(name: "primary_release_date.lte", value: "\(filters.yearTo)-12-31"))

        if filters.minRating > 0 {
            items.append(URLQueryItem(name: "vote_average.gte", value: String(format: "%.1f", Double(filters.minRating))))
        }

        if let languageCode = filters.languageCode, !languageCode.isEmpty {
            items.append(URLQueryItem(name: "with_original_language", value: languageCode))
        }

        if let query, !query.isEmpty {
            items.append(URLQueryItem(name: "with_text_query", value: query))
        }

        return items
    }

    var requiresLanguage: Bool {
        switch self {
        case .watchProviders, .releaseDates:
            return false
        default:
            return true
        }
    }
}
