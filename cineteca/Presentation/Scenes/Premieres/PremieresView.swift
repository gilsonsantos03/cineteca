import UIKit
import Cartography

protocol PremieresViewDelegate: AnyObject {
    func didTapBack()
    func didSelectTab(_ tab: PremieresModels.Tab)
    func didChangeMonth(_ month: Date)
    func didRequestCalendarRetry()
    func didTapActivate()
    func didSelectMovie(id movieId: Int)
}

final class PremieresView: UIView {

    // MARK: - Properties

    weak var delegate: PremieresViewDelegate?

    var visibleMonth: Date {
        calendarView.visibleMonth
    }

    // MARK: - UI Components

    private lazy var headerView = BackNavigationHeaderView(title: Strings.PremieresScene.title)
    private lazy var tabsView = PremieresTabsView()
    private lazy var calendarView = PremieresCalendarView()

    private lazy var watchlistView: PremieresWatchlistView = {
        let view = PremieresWatchlistView()
        view.isHidden = true
        return view
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        backgroundColor = .appBackground
        headerView.delegate = self
        tabsView.delegate = self
        calendarView.delegate = self
        watchlistView.delegate = self
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(headerView)
        addSubview(tabsView)
        addSubview(calendarView)
        addSubview(watchlistView)
    }

    private func setupConstraints() {
        constrainHeaderView()
        constrainTabsView()
        constrainContentView(calendarView)
        constrainContentView(watchlistView)
    }

    private func constrainHeaderView() {
        constrain(headerView, self) { header, superview in
            header.top == superview.safeAreaLayoutGuide.top + 8
            header.leading == superview.leading
            header.trailing == superview.trailing
        }
    }

    private func constrainTabsView() {
        constrain(tabsView, headerView, self) { tabs, header, superview in
            tabs.top == header.bottom + 8
            tabs.leading == superview.leading + 20
            tabs.trailing == superview.trailing - 20
        }
    }

    private func constrainContentView(_ contentView: UIView) {
        constrain(contentView, tabsView, self) { content, tabs, superview in
            content.top == tabs.bottom
            content.leading == superview.leading
            content.trailing == superview.trailing
            content.bottom == superview.bottom
        }
    }

    // MARK: - Public API

    func selectTab(_ tab: PremieresModels.Tab) {
        tabsView.select(tab)
        calendarView.isHidden = tab != .calendar
        watchlistView.isHidden = tab != .watchlist
    }

    func showContent(viewModel: PremieresModels.FetchPremieres.ViewModel) {
        watchlistView.showContent(viewModel: viewModel)
    }

    func showCalendarLoading() {
        calendarView.showLoading()
    }

    func showCalendar(days: [PremieresModels.CalendarDayViewModel]) {
        calendarView.showDays(days)
    }

    func showCalendarError() {
        calendarView.showError()
    }
}

// MARK: - BackNavigationHeaderViewDelegate

extension PremieresView: BackNavigationHeaderViewDelegate {
    func didTapBack() {
        delegate?.didTapBack()
    }
}

// MARK: - PremieresTabsViewDelegate

extension PremieresView: PremieresTabsViewDelegate {
    func didSelectTab(_ tab: PremieresModels.Tab) {
        selectTab(tab)
        delegate?.didSelectTab(tab)
    }
}

// MARK: - PremieresCalendarViewDelegate, PremieresWatchlistViewDelegate

extension PremieresView: PremieresCalendarViewDelegate, PremieresWatchlistViewDelegate {
    func didChangeMonth(_ month: Date) {
        delegate?.didChangeMonth(month)
    }

    func didRequestCalendarRetry() {
        delegate?.didRequestCalendarRetry()
    }

    func didTapActivate() {
        delegate?.didTapActivate()
    }

    func didSelectMovie(id movieId: Int) {
        delegate?.didSelectMovie(id: movieId)
    }
}
