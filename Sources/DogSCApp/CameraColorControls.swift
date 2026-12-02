import Foundation
import RecorderCore
import SwiftUI

struct CameraColorControls: View {
    @ObservedObject var model: AppModel

    private var settings: CameraColorSettings {
        model.recordingCameraColor
    }

    var body: some View {
        VStack(spacing: 4) {
            RecorderSaveToggleRow(
                title: "色彩调整",
                symbol: "slider.horizontal.3",
                isOn: Binding(
                    get: { model.recordingCameraColor.isEnabled },
                    set: { enabled in model.recordingCameraColor.isEnabled = enabled }
                )
            )

            if settings.isEnabled {
                VStack(spacing: 2) {
                    CameraColorSlider(
                        title: "色温",
                        value: $model.recordingCameraColor.temperature,
                        valueText: percent
                    )
                    CameraColorSlider(
                        title: "色相",
                        value: $model.recordingCameraColor.hue,
                        valueText: percent
                    )
                    CameraColorSlider(
                        title: "亮度",
                        value: $model.recordingCameraColor.brightness,
                        valueText: percent
                    )
                    CameraColorSlider(
                        title: "暗部",
                        value: $model.recordingCameraColor.shadows,
                        valueText: percent
                    )
                    CameraColorSlider(
                        title: "曝光",
                        value: $model.recordingCameraColor.exposure,
                        valueText: exposure
                    )
                    CameraColorSlider(
                        title: "饱和度",
                        value: $model.recordingCameraColor.saturation,
                        valueText: percent
                    )
                }
                .padding(.top, 2)
                .transition(.opacity.combined(with: .move(edge: .top)))

                HStack {
                    Spacer()
                    Button {
                        model.recordingCameraColor =
                            CameraBackgroundPresetCatalog.tone(
                                for: model.recordingCameraBackground
                            ) ?? CameraColorSettings(isEnabled: true)
                    } label: {
                        HStack(spacing: 4) {
                            EditorSymbol("arrow.counterclockwise", size: 10)
                            Text(appLocalized("重置"))
                        }
                        .font(.appUI(size: 11))
                        .foregroundStyle(RecorderStyle.muted)
                    }
                    .buttonStyle(RecorderPlainPressButtonStyle())
                    .accessibilityLabel(appLocalized("重置色彩调整"))
                }
                .padding(.horizontal, 2)
            }
        }
    }

    private func percent(_ value: Double) -> String {
        value == 0 ? "0" : String(format: "%+.0f%%", value * 100)
    }

    private func exposure(_ value: Double) -> String {
        value == 0 ? "0 EV" : String(format: "%+.2f EV", value * 1.5)
    }
}

private struct CameraColorSlider: View {
    let title: String
    @Binding var value: Double
    let valueText: (Double) -> String

    var body: some View {
        HStack(spacing: 8) {
            Text(appLocalized(title))
                .frame(width: 36, alignment: .leading)
            EditorSlider(
                value: $value,
                range: -1...1,
                formatValue: valueText,
                showsFloatingValue: false
            )
            Text(valueText(value))
                .monospacedDigit()
                .lineLimit(1)
                .frame(width: 58, alignment: .trailing)
        }
        .font(.appUI(size: 12))
        .padding(.horizontal, 10)
    }
}
