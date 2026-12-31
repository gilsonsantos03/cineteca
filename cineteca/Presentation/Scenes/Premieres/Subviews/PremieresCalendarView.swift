import UIKit
import Cartography

protocol PremieresCalendarViewDelegate: AnyObject {
    func didChangeMonth(_ month: Date)
    func didRequestCalendarRetry()
    func didSelectMovie(id movieId: Int)
}

final class PremieresCalendarView: UIView {

    // MARK: - Properties

    weak var delegate: PremieresCalendarViewDelegate?
    private(set) var visibleMonth: Date

    private static let monthsAhead = 12

    private let calendar: Calendar
    private var days: [PremieresModels.CalendarDayViewModel] = []
    private var daysByDate: [Date: PremieresModels.CalendarDayViewModel] = [:]
    private var selectedDate: Date?

    private var displayedDays: [PremieresModels.CalendarDayViewModel] {
        guard let selectedDate else { return days }
        return days.filter { $0.date == selectedDate }
    }

    // MARK: - UI Components

    private lazy var daySelection = UICalendarSelectionSingleDate(delegate: self)

    private lazy var monthView: UICalendarView = {
        let view = UICalendarView()
        view.calendar = calendar
        view.locale = LanguageManager.locale
        view.tintColor = .accentYellow
        view.backgroundColor = .cardBackground
        view.layer.cornerRadius = 14
        view.clipsToBounds = true
        view.availableDateRange = availableDateRange
        view.delegate = self
        view.selectionBehavior = daySelection
        return view
    }()

    private lazy var monthContainerView: UIView = {
        let view = UIView()
        view.addSubview(monthView)
        return view
    }()

    private lazy var statusView: PremieresCalendarStatusView = {
        let view = PremieresCalendarStatusView()
        view.delegate = self
        return view
    }()

    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .grouped)
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.sectionHeaderTopPadding = 0
        tableView.sectionFooterHeight = .leastNonzeroMagnitude
        tableView.estimatedRowHeight = 114
        tableView.estimatedSectionHeaderHeight = 52
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(PremiereCell.self, forCellReuseIdentifier: PremiereCell.reuseId)
        tableView.register(
            PremieresDayHeaderView.self,
            forHeaderFooterViewReuseIdentifier: PremieresDayHeaderView.reuseId
        )
        return tableView
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = LanguageManager.locale
        self.calendar = calendar
        visibleMonth = calendar.dateInterval(of: .month, for: Date())?.start ?? Date()
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateMonthContainerSize()
    }

    // MARK: - Setup

    private func setup() {
        addSubview(tableView)
        constrainTableView()
        constrainMonthView()
    }

    private func constrainTableView() {
        constrain(tableView, self) { table, superview in
            table.edges == superview.edges
        }
    }

    private func constrainMonthView() {
        constrain(monthView, monthContainerView) { month, container in
            month.top == container.top + 16
            month.leading == container.leading + 20
            month.trailing == container.trailing - 20 ~ LayoutPriority(999)
            month.bottom == container.bottom ~ LayoutPriority(999)
        }
    }

    private func updateMonthContainerSize() {
        guard bounds.width > 0 else { return }
        let size = monthContainerView.systemLayoutSizeFitting(
            CGSize(width: bounds.width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        guard tableView.tableHeaderView == nil || monthContainerView.frame.size != size else { return }
        monthContainerView.frame = CGRect(origin: .zero, size: size)
        tableView.tableHeaderView = monthContainerView
    }

    // MARK: - Public API

    func showLoading() {
        days = []
        showStatus(.loading)
        tableView.reloadData()
    }

    func showDays(_ days: [PremieresModels.CalendarDayViewModel]) {
        let previousDates = daysByDate.keys.filter(isInVisibleMonth)
        previousDates.forEach { daysByDate[$0] = nil }
        days.forEach { daysByDate[$0.date] = $0 }
        self.days = days
        if let selectedDate, daysByDate[selectedDate] == nil {
            clearSelection()
        }
        showStatus(days.isEmpty ? .empty : nil)
        reloadMonthDecorations(for: Set(previousDates).union(days.map(\.date)))
        tableView.reloadData()
    }

    func showError() {
        days = []
        showStatus(.error)
        tableView.reloadData()
    }

    // MARK: - Helpers

    private var availableDateRange: DateInterval {
        let end = calendar.date(
            byAdding: DateComponents(month: Self.monthsAhead + 1, second: -1),
            to: visibleMonth
        )
        return DateInterval(start: visibleMonth, end: end ?? visibleMonth)
    }

    private func isInVisibleMonth(_ date: Date) -> Bool {
        calendar.isDate(date, equalTo: visibleMonth, toGranularity: .month)
    }

    private func reloadMonthDecorations(for dates: Set<Date>) {
        daySelection.updateSelectableDates()
        guard !dates.isEmpty else { return }
        monthView.reloadDecorations(
            forDateComponents: dates.map {
                calendar.dateComponents([.calendar, .era, .year, .month, .day], from: $0)
            },
            animated: false
        )
    }

    private func showStatus(_ status: PremieresCalendarStatusView.Status?) {
        guard let status else {
            tableView.tableFooterView = nil
            return
        }
        statusView.show(status)
        statusView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 160)
        tableView.tableFooterView = statusView
    }

    private func clearSelection() {
        selectedDate = nil
        daySelection.setSelected(nil, animated: true)
    }

    private func day(for dateComponents: DateComponents) -> PremieresModels.CalendarDayViewModel? {
        calendar.date(from: DateComponents(
            year: dateComponents.year,
            month: dateComponents.month,
            day: dateComponents.day
        )).flatMap { daysByDate[$0] }
    }
}

// MARK: - UICalendarViewDelegate

extension PremieresCalendarView: UICalendarViewDelegate {
    func calendarView(
        _ calendarView: UICalendarView,
        decorationFor dateComponents: DateComponents
    ) -> UICalendarView.Decoration? {
        guard let day = day(for: dateComponents) else { return nil }
        return .default(color: day.hasWatchlistMovie ? .accentYellow : .textSecondary)
    }

    func calendarView(
        _ calendarView: UICalendarView,
        didChangeVisibleDateComponentsFrom previousDateComponents: DateComponents
    ) {
        let visibleComponents = calendarView.visibleDateComponents
        guard
            let month = calendar.date(from: DateComponents(
                year: visibleComponents.year,
                month: visibleComponents.month
            )),
            month != visibleMonth
        else { return }
        visibleMonth = month
        clearSelection()
        delegate?.didChangeMonth(month)
    }
}

// MARK: - UICalendarSelectionSingleDateDelegate

extension PremieresCalendarView: UICalendarSelectionSingleDateDelegate {
    func dateSelection(
        _ selection: UICalendarSelectionSingleDate,
        canSelectDate dateComponents: DateComponents?
    ) -> Bool {
        guard let dateComponents else { return true }
        return day(for: dateComponents) != nil
    }

    func dateSelection(
        _ selection: UICalendarSelectionSingleDate,
        didSelectDate dateComponents: DateComponents?
    ) {
        selectedDate = dateComponents.flatMap(day)?.date
        tableView.reloadData()
    }
}

// MARK: - UITableViewDataSource, UITableViewDelegate

extension PremieresCalendarView: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int {
        displayedDays.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        displayedDays[section].premieres.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PremiereCell.reuseId, for: indexPath)
        guard let premiereCell = cell as? PremiereCell else { return cell }
        premiereCell.configure(viewModel: displayedDays[indexPath.section].premieres[indexPath.row])
        premiereCell.cardDelegate = self
        return premiereCell
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let view = tableView.dequeueReusableHeaderFooterView(withIdentifier: PremieresDayHeaderView.reuseId)
        guard let headerView = view as? PremieresDayHeaderView else { return view }
        headerView.configure(title: displayedDays[section].title, showsAllButton: selectedDate != nil)
        headerView.delegate = self
        return headerView
    }
}

// MARK: - PremiereCardViewDelegate

extension PremieresCalendarView: PremiereCardViewDelegate {
    func didSelectMovie(id movieId: Int) {
        delegate?.didSelectMovie(id: movieId)
    }
}

// MARK: - PremieresDayHeaderViewDelegate

extension PremieresCalendarView: PremieresDayHeaderViewDelegate {
    func didTapShowAll() {
        clearSelection()
        tableView.reloadData()
    }
}

// MARK: - PremieresCalendarStatusViewDelegate

extension PremieresCalendarView: PremieresCalendarStatusViewDelegate {
    func didTapRetry() {
        delegate?.didRequestCalendarRetry()
    }
}
