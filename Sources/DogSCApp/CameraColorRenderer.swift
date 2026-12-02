import CoreImage
import RecorderCore

/// Person-side colour grading shared by the live bubble and final render.
/// It runs before background replacement so image/solid backgrounds stay
/// untouched while a blurred real background follows the person's grade.
enum CameraColorRenderer {
    static func apply(to source: CIImage, settings: CameraColorSettings) -> CIImage {
        guard settings.isEnabled else { return source }
        var image = source

        if settings.exposure != 0 {
            image = image.applyingFilter("CIExposureAdjust", parameters: [
                kCIInputEVKey: settings.exposure * 1.5,
            ])
        }

        if settings.temperature != 0 {
            image = image.applyingFilter("CITemperatureAndTint", parameters: [
                "inputNeutral": CIVector(x: 6500, y: 0),
                "inputTargetNeutral": CIVector(
                    x: 6500 - settings.temperature * 2500,
                    y: 0
                ),
            ])
        }

        if settings.hue != 0 {
            image = image.applyingFilter("CIHueAdjust", parameters: [
                kCIInputAngleKey: settings.hue * .pi,
            ])
        }

        if settings.brightness != 0 || settings.saturation != 0 {
            image = image.applyingFilter("CIColorControls", parameters: [
                kCIInputBrightnessKey: settings.brightness * 0.25,
                kCIInputSaturationKey: 1 + settings.saturation * 0.8,
                kCIInputContrastKey: 1,
            ])
        }

        if settings.shadows != 0 {
            let lift = settings.shadows * 0.18
            image = image.applyingFilter("CIToneCurve", parameters: [
                "inputPoint0": CIVector(x: 0, y: 0),
                "inputPoint1": CIVector(x: 0.25, y: 0.25 + lift),
                "inputPoint2": CIVector(x: 0.5, y: 0.5 + lift * 0.35),
                "inputPoint3": CIVector(x: 0.75, y: 0.75),
                "inputPoint4": CIVector(x: 1, y: 1),
            ])
        }

        return image.cropped(to: source.extent)
    }
}
