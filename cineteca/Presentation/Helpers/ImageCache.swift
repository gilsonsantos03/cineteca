import UIKit

enum ImageCache {
    private static let memoryLimit = 100 * 1024 * 1024
    private static let diskLimit = 200 * 1024 * 1024

    static let session: URLSession = {
        let directory = FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("Images", isDirectory: true)
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(
            memoryCapacity: 0,
            diskCapacity: diskLimit,
            directory: directory
        )
        return URLSession(configuration: configuration)
    }()

    private static let images: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = memoryLimit
        return cache
    }()

    static func image(for url: URL) -> UIImage? {
        images.object(forKey: url as NSURL)
    }

    static func store(_ image: UIImage, for url: URL) {
        let pixels = image.size.width * image.size.height * image.scale * image.scale
        images.setObject(image, forKey: url as NSURL, cost: Int(pixels) * 4)
    }
}
