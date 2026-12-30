import UIKit

extension UIButton {
    func bounceSymbol() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        layoutIfNeeded()
        imageView?.addSymbolEffect(.bounce, options: .nonRepeating)
    }
}
