import ImageIO
import UIKit

enum ProfilePhotoEncoder {
    private static let maxPixelSize: CGFloat = 512
    private static let compressionQuality: CGFloat = 0.8

    static func jpegData(from data: Data) -> Data? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else {
            return nil
        }
        return UIImage(cgImage: thumbnail).jpegData(compressionQuality: compressionQuality)
    }

    static func jpegData(from image: UIImage) -> Data? {
        let longestSide = max(image.size.width, image.size.height)
        guard longestSide > 0 else { return nil }

        let ratio = min(1, maxPixelSize / longestSide)
        let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format)
            .jpegData(withCompressionQuality: compressionQuality) { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
    }
}
