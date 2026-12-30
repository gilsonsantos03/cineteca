import Foundation

struct ReleaseDateFormatter {
    enum MonthStyle: String {
        case abbreviated = "MMM"
        case full = "MMMM"
    }

    private let calendar = Calendar(identifier: .gregorian)
    private let currentYearFormatter: DateFormatter
    private let otherYearFormatter: DateFormatter

    init(monthStyle: MonthStyle = .abbreviated) {
        currentYearFormatter = Self.makeFormatter(template: "d" + monthStyle.rawValue)
        otherYearFormatter = Self.makeFormatter(template: "d" + monthStyle.rawValue + "yyyy")
    }

    func string(from date: Date) -> String {
        let isCurrentYear = calendar.isDate(date, equalTo: Date(), toGranularity: .year)
        return (isCurrentYear ? currentYearFormatter : otherYearFormatter).string(from: date)
    }

    private static func makeFormatter(template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = LanguageManager.locale
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }
}
