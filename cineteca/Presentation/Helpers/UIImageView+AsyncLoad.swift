import UIKit

private var taskKey: UInt8 = 0

extension UIImageView {
    func loadImage(from url: URL?, placeholder: UIImage? = nil) {
        imageTask?.cancel()
        imageTask = nil
        image = placeholder
        guard let url else { return }
        if let cachedImage = ImageCache.image(for: url) {
            image = cachedImage
            return
        }
        let task = ImageCache.session.dataTask(with: url) { [weak self] data, _, _ in
            guard let data, let downloadedImage = UIImage(data: data) else { return }
            let image = downloadedImage.preparingForDisplay() ?? downloadedImage
            ImageCache.store(image, for: url)
            DispatchQueue.main.async {
                guard self?.imageTask?.originalRequest?.url == url else { return }
                self?.image = image
            }
        }
        imageTask = task
        task.resume()
    }

    private var imageTask: URLSessionDataTask? {
        get { objc_getAssociatedObject(self, &taskKey) as? URLSessionDataTask }
        set { objc_setAssociatedObject(self, &taskKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }
}
