import AppKit
import RecorderCore
import SwiftUI

struct CameraBackgroundControls: View {
    @ObservedObject var model: AppModel

    private var settings: CameraBackgroundSettings {
        model.recordingCameraBackground
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(appLocalized("背景替换"), systemImage: "person.crop.rectangle")
                .font(.appUI(size: 13))
            modePicker

            switch settings.mode {
            case .off:
                EmptyView()
            case .blur:
                slider("模糊强度", $model.recordingCameraBackground.blurStrength)
            case .color:
                colorRow
            case .image:
                VStack(alignment: .leading, spacing: 6) {
                    builtInPresets
                    imageRow
                }
            }
        }
        .foregroundStyle(RecorderStyle.ink)
    }

    private var modePicker: some View {
        HStack(spacing: 2) {
            ForEach(CameraBackgroundMode.allCases) { mode in
                let selected = settings.mode == mode
                Button {
                    model.setRecordingBackgroundMode(mode)
                } label: {
                    Text(appLocalized(mode.rawValue))
                        .font(.appUI(size: 11.5, weight: .medium))
                        .foregroundStyle(selected ? RecorderStyle.ink : RecorderStyle.muted)
                        .frame(maxWidth: .infinity, minHeight: 26)
                        .background(
                            selected ? RecorderStyle.selection : .clear,
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                        )
                }
                .buttonStyle(RecorderPlainPressButtonStyle())
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RecorderStyle.well, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var colorRow: some View {
        HStack(spacing: 8) {
            Text(appLocalized("颜色")).font(.appUI(size: 12))
            Spacer(minLength: 8)
            ColorPicker(
                "",
                selection: Binding(
                    get: { Color(hex: settings.color) },
                    set: { model.recordingCameraBackground.color = $0.hexColor }
                ),
                supportsOpacity: false
            )
            .labelsHidden()
            .frame(width: 44)
        }
        .padding(.horizontal, 2)
    }

    private var imageRow: some View {
        VStack(alignment: .leading, spacing: 5) {
            Button {
                Task { await model.chooseRecordingCameraBackgroundImage() }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "photo")
                    Text(appLocalized(settings.imageSource == nil ? "选择本地图片" : "更换本地图片"))
                    Spacer(minLength: 4)
                }
                .font(.appUI(size: 12, weight: .medium))
                .padding(.horizontal, 9)
                .frame(maxWidth: .infinity, minHeight: 30)
                .background(RecorderStyle.well, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(RecorderPlainPressButtonStyle())
            .accessibilityLabel(appLocalized("选择摄像头背景图片"))

            if let source = settings.imageSource, source.isLocalImage {
                Text(URL(fileURLWithPath: source.path).lastPathComponent)
                    .font(.appUI(size: 11))
                    .foregroundStyle(RecorderStyle.muted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .padding(.horizontal, 2)
            }
        }
    }

    private var builtInPresets: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(appLocalized("内置背景"))
                .font(.appUI(size: 11))
                .foregroundStyle(RecorderStyle.muted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(CameraBackgroundPresetCatalog.all) { preset in
                        let selected = settings.imageSource == .builtIn(name: preset.id)
                        Button {
                            selectBuiltIn(preset)
                        } label: {
                            VStack(spacing: 3) {
                                Group {
                                    if let image = CameraBackgroundPresetCatalog.thumbnail(for: preset) {
                                        Image(nsImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                    } else {
                                        RecorderStyle.well
                                    }
                                }
                                .frame(width: 76, height: 43)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .strokeBorder(
                                            selected ? RecorderStyle.positiveInk : RecorderStyle.line,
                                            lineWidth: selected ? 1.5 : 0.5
                                        )
                                }
                                Text(appLocalized(preset.title))
                                    .font(.appUI(size: 10))
                                    .foregroundStyle(selected ? RecorderStyle.ink : RecorderStyle.muted)
                                    .lineLimit(1)
                            }
                            .frame(width: 80)
                            .padding(.vertical, 2)
                        }
                        .buttonStyle(RecorderPlainPressButtonStyle())
                        .accessibilityLabel(appLocalized(preset.title))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
        }
    }

    private func selectBuiltIn(_ preset: CameraBackgroundPreset) {
        var updated = model.recordingCameraBackground
        updated.mode = .image
        updated.imageSource = .builtIn(name: preset.id)
        model.recordingCameraBackground = updated
        model.recordingCameraColor = preset.tone
    }

    private func slider(_ title: String, _ amount: Binding<Double>) -> some View {
        HStack(spacing: 8) {
            Text(appLocalized(title))
            EditorSlider(value: amount, range: 0...1, formatValue: {
                $0.formatted(.percent.precision(.fractionLength(0)))
            }, showsFloatingValue: false)
            .accessibilityLabel(appLocalized(title))
            Text(amount.wrappedValue.formatted(.percent.precision(.fractionLength(0))))
                .monospacedDigit().frame(width: 34, alignment: .trailing)
        }
        .font(.appUI(size: 12)).padding(.horizontal, 10)
    }
}

private extension CameraBackgroundImageSource {
    var isLocalImage: Bool {
        switch self {
        case .builtIn: false
        case .projectImage, .systemImage: true
        }
    }
}
