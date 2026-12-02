import Foundation

public struct CameraColorSettings: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    public var temperature: Double {
        didSet { temperature = Self.clamped(temperature) }
    }
    public var hue: Double {
        didSet { hue = Self.clamped(hue) }
    }
    public var brightness: Double {
        didSet { brightness = Self.clamped(brightness) }
    }
    public var shadows: Double {
        didSet { shadows = Self.clamped(shadows) }
    }
    public var exposure: Double {
        didSet { exposure = Self.clamped(exposure) }
    }
    public var saturation: Double {
        didSet { saturation = Self.clamped(saturation) }
    }

    public init(
        isEnabled: Bool = false,
        temperature: Double = 0,
        hue: Double = 0,
        brightness: Double = 0,
        shadows: Double = 0,
        exposure: Double = 0,
        saturation: Double = 0
    ) {
        self.isEnabled = isEnabled
        self.temperature = Self.clamped(temperature)
        self.hue = Self.clamped(hue)
        self.brightness = Self.clamped(brightness)
        self.shadows = Self.clamped(shadows)
        self.exposure = Self.clamped(exposure)
        self.saturation = Self.clamped(saturation)
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled, temperature, hue, brightness, shadows, exposure, saturation
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let temperature = try container.decodeIfPresent(Double.self, forKey: .temperature) ?? 0
        let hue = try container.decodeIfPresent(Double.self, forKey: .hue) ?? 0
        let brightness = try container.decodeIfPresent(Double.self, forKey: .brightness) ?? 0
        let shadows = try container.decodeIfPresent(Double.self, forKey: .shadows) ?? 0
        let exposure = try container.decodeIfPresent(Double.self, forKey: .exposure) ?? 0
        let saturation = try container.decodeIfPresent(Double.self, forKey: .saturation) ?? 0
        self.init(
            isEnabled: try container.decodeIfPresent(Bool.self, forKey: .isEnabled)
                ?? Self.hasAdjustments(
                    temperature: temperature,
                    hue: hue,
                    brightness: brightness,
                    shadows: shadows,
                    exposure: exposure,
                    saturation: saturation
                ),
            temperature: temperature,
            hue: hue,
            brightness: brightness,
            shadows: shadows,
            exposure: exposure,
            saturation: saturation
        )
    }

    private static func hasAdjustments(
        temperature: Double,
        hue: Double,
        brightness: Double,
        shadows: Double,
        exposure: Double,
        saturation: Double
    ) -> Bool {
        abs(temperature) > 0.0001
            || abs(hue) > 0.0001
            || abs(brightness) > 0.0001
            || abs(shadows) > 0.0001
            || abs(exposure) > 0.0001
            || abs(saturation) > 0.0001
    }

    private static func clamped(_ value: Double) -> Double {
        value.isFinite ? min(max(value, -1), 1) : 0
    }
}
