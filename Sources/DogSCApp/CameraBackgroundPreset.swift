import AppKit
import ImageIO
import RecorderCore

struct CameraBackgroundPreset: Identifiable, Sendable {
    let id: String
    let title: String
    let tone: CameraColorSettings
}

enum CameraBackgroundDefaults {
    static let settings = CameraBackgroundSettings(
        mode: .image,
        imageSource: .builtIn(name: "italian-modern")
    )
    static let tone = CameraColorSettings(
        isEnabled: true,
        temperature: -0.1,
        brightness: 0.02,
        shadows: 0.08,
        exposure: 0.03,
        saturation: -0.03
    )
}

@MainActor
enum CameraBackgroundPresetCatalog {
    static let all: [CameraBackgroundPreset] = [
        .init(id: "italian-modern", title: "意式风", tone: CameraBackgroundDefaults.tone),
        .init(id: "wood-warm", title: "原木风", tone: .init(
            isEnabled: true, temperature: 0.17, brightness: 0.02,
            shadows: 0.07, exposure: 0.02, saturation: 0.03
        )),
        .init(id: "italian-warm", title: "海浪风", tone: .init(
            isEnabled: true, temperature: -0.03, brightness: 0.04,
            shadows: 0.06, exposure: 0.03, saturation: 0.02
        )),
        .init(id: "wabi-sabi", title: "侘寂风", tone: .init(
            isEnabled: true, temperature: 0.05, brightness: 0.01,
            shadows: 0.11, exposure: 0.01, saturation: -0.12
        )),
        .init(id: "cyberpunk-neon", title: "赛博风", tone: .init(
            isEnabled: true, temperature: -0.13, hue: 0.05, brightness: -0.03,
            shadows: 0.06, exposure: 0.03, saturation: 0.18
        )),
        .init(id: "new-chinese", title: "新中式风", tone: .init(
            isEnabled: true, temperature: 0.08, brightness: 0.01,
            shadows: 0.08, exposure: 0.01, saturation: -0.04
        )),
    ]

    private final class ThumbnailCache: @unchecked Sendable {
        let images = NSCache<NSString, NSImage>()
        init() { images.countLimit = 6 }
    }

    private static let thumbnails = ThumbnailCache()

    static func tone(for settings: CameraBackgroundSettings) -> CameraColorSettings? {
        guard settings.mode == .image,
              let source = settings.imageSource,
              case let .builtIn(name) = source
        else { return nil }
        return all.first { $0.id == name }?.tone
    }

    static func title(for source: CameraBackgroundImageSource) -> String? {
        guard case let .builtIn(name) = source else { return nil }
        return all.first { $0.id == name }.map { appLocalized($0.title) }
    }

    static func thumbnail(for preset: CameraBackgroundPreset) -> NSImage? {
        let key = preset.id as NSString
        if let cached = thumbnails.images.object(forKey: key) { return cached }
        guard let url = Bundle.main.url(
            forResource: preset.id,
            withExtension: "jpg",
            subdirectory: "CameraBackgrounds"
        ), let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 320,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            options as CFDictionary
        ) else { return nil }
        let thumbnail = NSImage(
            cgImage: image,
            size: NSSize(width: image.width, height: image.height)
        )
        thumbnails.images.setObject(thumbnail, forKey: key)
        return thumbnail
    }
}
