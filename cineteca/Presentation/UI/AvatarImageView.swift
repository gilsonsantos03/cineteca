import UIKit

final class AvatarImageView: UIImageView {

    // MARK: - Properties

    private static let placeholder = UIImage(systemName: "person.fill")

    private var avatarURL: URL?

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Setup

    private func setup() {
        contentMode = .scaleAspectFill
        clipsToBounds = true
        backgroundColor = .cardBackground
        tintColor = .textSecondary
        image = Self.placeholder
    }

    // MARK: - Configure

    func configure(url: URL?) {
        guard url != avatarURL || image === Self.placeholder else { return }
        avatarURL = url
        loadImage(from: url, placeholder: Self.placeholder)
    }

    func configure(image: UIImage?) {
        avatarURL = nil
        loadImage(from: nil, placeholder: image ?? Self.placeholder)
    }
}
