import CoreImage
import CoreVideo
import Foundation
import RecorderCore
import Vision

/// Replaces the camera background while preserving the person. The same
/// operation feeds the live camera bubble and the recorded composition.
enum CameraBackgroundRenderer {
    private static let context = CIContext(options: [.cacheIntermediates: false])
    private static let maskCache = PersonMaskCache()
    private static let backgroundCache = BackgroundImageCache()

    static func apply(
        to source: CIImage,
        settings: CameraBackgroundSettings
    ) -> CIImage {
        guard settings.isEnabled, valid(source.extent) else { return source }
        guard let mask = maskCache.mask(for: source) else { return source }
        let background = backgroundImage(for: source, settings: settings)
        return source.applyingFilter("CIBlendWithMask", parameters: [
            kCIInputBackgroundImageKey: background,
            kCIInputMaskImageKey: mask,
        ]).cropped(to: source.extent)
    }

    private static func backgroundImage(
        for source: CIImage,
        settings: CameraBackgroundSettings
    ) -> CIImage {
        let extent = source.extent
        switch settings.mode {
        case .off:
            return source
        case .blur:
            return blurredBackground(source, strength: settings.blurStrength)
        case .color:
            return CIImage(color: ciColor(settings.color)).cropped(to: extent)
        case .image:
            if let image = backgroundCache.image(for: settings.imageSource) {
                return aspectFill(image, to: extent)
            }
            return blurredBackground(source, strength: settings.blurStrength)
        }
    }

    private static func blurredBackground(_ source: CIImage, strength: Double) -> CIImage {
        let extent = source.extent
        let radius = max(
            8,
            min(extent.width, extent.height) * (0.010 + 0.040 * strength)
        )
        return source
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])
            .cropped(to: extent)
    }

    private static func aspectFill(_ image: CIImage, to rect: CGRect) -> CIImage {
        let normalized = image.transformed(
            by: CGAffineTransform(
                translationX: -image.extent.minX,
                y: -image.extent.minY
            )
        )
        let scale = max(
            rect.width / max(normalized.extent.width, 1),
            rect.height / max(normalized.extent.height, 1)
        )
        let scaled = normalized.transformed(
            by: CGAffineTransform(scaleX: scale, y: scale)
        )
        return scaled
            .transformed(
                by: CGAffineTransform(
                    translationX: rect.midX - scaled.extent.midX,
                    y: rect.midY - scaled.extent.midY
                )
            )
            .cropped(to: rect)
    }

    private static func valid(_ extent: CGRect) -> Bool {
        !extent.isNull && !extent.isInfinite && extent.width > 1 && extent.height > 1
    }

    private static func ciColor(_ color: HexColor) -> CIColor {
        let components = color.components
        return CIColor(
            red: CGFloat(components.red),
            green: CGFloat(components.green),
            blue: CGFloat(components.blue)
        )
    }
}

private final class PersonMaskCache: @unchecked Sendable {
    private final class Entry {
        let image: CIImage?
        init(_ image: CIImage?) { self.image = image }
    }

    private let cache = NSCache<CIImage, Entry>()
    private let context = CIContext(options: [.cacheIntermediates: false])

    init() { cache.countLimit = 3 }

    func mask(for source: CIImage) -> CIImage? {
        if let entry = cache.object(forKey: source) { return entry.image }
        let mask = makeMask(for: source)
        cache.setObject(Entry(mask), forKey: source)
        return mask
    }

    private func makeMask(for source: CIImage) -> CIImage? {
        let analysis = analysisImage(source)
        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .balanced
        request.outputPixelFormat = kCVPixelFormatType_OneComponent8
        let handler = VNImageRequestHandler(
            ciImage: analysis,
            orientation: .up,
            options: [.ciContext: context]
        )
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        guard let observation = request.results?.first else { return nil }
        let buffer = CIImage(cvPixelBuffer: observation.pixelBuffer)
        return scaledMask(buffer, for: source.extent)
    }

    private func analysisImage(_ source: CIImage) -> CIImage {
        let extent = source.extent
        let scale = min(1, 512 / max(extent.width, extent.height))
        return source
            .transformed(
                by: CGAffineTransform(
                    translationX: -extent.minX,
                    y: -extent.minY
                )
            )
            .transformed(
                by: CGAffineTransform(scaleX: scale, y: scale)
            )
    }

    private func scaledMask(_ mask: CIImage, for target: CGRect) -> CIImage? {
        let extent = mask.extent
        guard extent.width > 1, extent.height > 1 else { return nil }
        let scaled = mask
            .transformed(
                by: CGAffineTransform(
                    translationX: -extent.minX,
                    y: -extent.minY
                )
            )
            .transformed(
                by: CGAffineTransform(
                    scaleX: target.width / extent.width,
                    y: target.height / extent.height
                )
            )
            .transformed(
                by: CGAffineTransform(
                    translationX: target.minX,
                    y: target.minY
                )
            )
        let radius = max(1.5, min(target.width, target.height) * 0.0025)
        return scaled
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])
            .cropped(to: target)
    }
}

private final class BackgroundImageCache: @unchecked Sendable {
    private let cache = NSCache<NSString, CIImage>()

    init() { cache.countLimit = 6 }

    func image(for source: CameraBackgroundImageSource?) -> CIImage? {
        guard let source else { return nil }
        let key = source.path as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let url: URL
        switch source {
        case let .builtIn(name):
            guard let builtIn = Bundle.main.url(
                forResource: name,
                withExtension: "jpg",
                subdirectory: "CameraBackgrounds"
            ) ?? Bundle.main.url(
                forResource: name,
                withExtension: "png",
                subdirectory: "CameraBackgrounds"
            ) else { return nil }
            url = builtIn
        case let .projectImage(relativePath):
            url = ProjectFiles.url(relativePath)
        case let .systemImage(absolutePath):
            url = URL(fileURLWithPath: absolutePath)
        }
        guard FileManager.default.isReadableFile(atPath: url.path),
              let image = CIImage(
                contentsOf: url,
                options: [.applyOrientationProperty: true]
              ) else {
            return nil
        }
        cache.setObject(image, forKey: key)
        return image
    }
}
