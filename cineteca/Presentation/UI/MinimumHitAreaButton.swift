import UIKit

final class MinimumHitAreaButton: UIButton {

    // MARK: - Properties

    private static let minimumLength: CGFloat = 44

    // MARK: - Hit Testing

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let horizontalInset = min(0, (bounds.width - Self.minimumLength) / 2)
        let verticalInset = min(0, (bounds.height - Self.minimumLength) / 2)
        return bounds.insetBy(dx: horizontalInset, dy: verticalInset).contains(point)
    }
}
