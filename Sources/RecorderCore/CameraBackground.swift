import Foundation

public enum CameraBackgroundMode: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case off = "关闭"
    case blur = "模糊"
    case color = "纯色"
    case image = "图片"

    public var id: String { rawValue }
}

public enum CameraBackgroundImageSource: Codable, Equatable, Sendable {
    case builtIn(name: String)
    case projectImage(relativePath: String)
    case systemImage(absolutePath: String)

    public var path: String {
        switch self {
        case let .builtIn(name): "builtin:\(name)"
        case let .projectImage(relativePath): relativePath
        case let .systemImage(absolutePath): absolutePath
        }
    }
}

public struct CameraBackgroundSettings: Codable, Equatable, Sendable {
    public var mode: CameraBackgroundMode
    public var blurStrength: Double {
        didSet { blurStrength = Self.clamped(blurStrength) }
    }
    public var color: HexColor
    public var imageSource: CameraBackgroundImageSource?

    public var isEnabled: Bool { mode != .off }

    public init(
        mode: CameraBackgroundMode = .off,
        blurStrength: Double = 0.45,
        color: HexColor = .defaultBackground,
        imageSource: CameraBackgroundImageSource? = nil
    ) {
        self.mode = mode
        self.blurStrength = Self.clamped(blurStrength)
        self.color = color
        self.imageSource = imageSource
    }

    private enum CodingKeys: String, CodingKey {
        case mode, blurStrength, color, imageSource
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            mode: try container.decodeIfPresent(CameraBackgroundMode.self, forKey: .mode) ?? .off,
            blurStrength: try container.decodeIfPresent(Double.self, forKey: .blurStrength) ?? 0.45,
            color: try container.decodeIfPresent(HexColor.self, forKey: .color) ?? .defaultBackground,
            imageSource: try container.decodeIfPresent(
                CameraBackgroundImageSource.self,
                forKey: .imageSource
            )
        )
    }

    private static func clamped(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }
}
