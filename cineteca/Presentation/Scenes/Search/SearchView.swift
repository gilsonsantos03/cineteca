import UIKit
import Cartography

protocol SearchViewDelegate: AnyObject {
    func didChangeQuery(_ query: String)
    func didSubmitQuery(_ query: String)
    func didTapFilter()
    func didSelectMovie(at index: Int)
    func didRequestRetry()
}

final class SearchView: UIView {

    // MARK: - Properties

    weak var delegate: SearchViewDelegate?

    // MARK: - UI Components

    private lazy var searchBarView = SearchBarView()
    private lazy var searchContentView = SearchContentView()

    private lazy var dismissKeyboardTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        gesture.cancelsTouchesInView = false
        gesture.delegate = self
        return gesture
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
        searchBarView.delegate = self
        searchContentView.delegate = self
        addGestureRecognizer(dismissKeyboardTapGesture)
        setupSubviews()
        setupConstraints()
    }

    private func setupSubviews() {
        addSubview(searchBarView)
        addSubview(searchContentView)
    }

    private func setupConstraints() {
        constrainSearchBarView()
        constrainSearchContentView()
    }

    private func constrainSearchBarView() {
        constrain(searchBarView, self) { bar, superview in
            bar.top == superview.safeAreaLayoutGuide.top + 16
            bar.leading == superview.leading
            bar.trailing == superview.trailing
        }
    }

    private func constrainSearchContentView() {
        constrain(searchContentView, searchBarView, self) { content, bar, superview in
            content.top == bar.bottom
            content.leading == superview.leading
            content.trailing == superview.trailing
            content.bottom == superview.bottom
        }
    }

    // MARK: - Public API

    func showLoading(mode: SearchModels.DisplayMode) {
        searchContentView.showLoading(mode: mode)
    }

    func showMovies(movies: [SearchModels.MovieGridViewModel], mode: SearchModels.DisplayMode) {
        searchContentView.showMovies(movies: movies, mode: mode)
    }

    func showError() {
        searchContentView.showError()
    }

    // MARK: - Actions

    @objc private func dismissKeyboard() {
        endEditing(true)
    }
}

// MARK: - UIGestureRecognizerDelegate

extension SearchView: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldReceive touch: UITouch
    ) -> Bool {
        var touchedView = touch.view
        while let view = touchedView {
            guard !(view is UITextField) else {
                return false
            }
            touchedView = view.superview
        }
        return true
    }
}

// MARK: - SearchBarViewDelegate

extension SearchView: SearchBarViewDelegate {
    func didChangeText(_ text: String) {
        delegate?.didChangeQuery(text)
    }

    func didSubmitQuery(_ query: String) {
        delegate?.didSubmitQuery(query)
    }

    func didTapFilter() {
        endEditing(true)
        delegate?.didTapFilter()
    }
}

// MARK: - SearchContentViewDelegate

extension SearchView: SearchContentViewDelegate {
    func didSelectMovie(at index: Int) {
        delegate?.didSelectMovie(at: index)
    }

    func didRequestRetry() {
        delegate?.didRequestRetry()
    }
}
