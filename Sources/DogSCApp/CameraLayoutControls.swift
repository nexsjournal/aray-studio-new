import RecorderCore
import SwiftUI

struct CameraLayoutControls: View {
    @AppStorage(AppPreferences.recordingCameraLayoutKey)
    private var layout = RecordingCameraLayout.bubble

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                EditorSymbol("rectangle.split.2x1", size: 18)
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 18)
                    .foregroundStyle(RecorderStyle.muted)
                Text(appLocalized("人物布局"))
                    .font(.appUI(size: 13))
                Spacer(minLength: 4)
                Text(layout.detail)
                    .font(.appUI(size: 10.5))
                    .foregroundStyle(RecorderStyle.muted)
                    .lineLimit(1)
            }

            HStack(spacing: 2) {
                ForEach(RecordingCameraLayout.allCases) { option in
                    let selected = layout == option
                    Button {
                        layout = option
                    } label: {
                        Text(option.shortLabel)
                            .font(.appUI(size: 11.5, weight: .medium))
                            .foregroundStyle(selected ? RecorderStyle.ink : RecorderStyle.muted)
                            .frame(maxWidth: .infinity, minHeight: 26)
                            .background(
                                selected ? RecorderStyle.selection : .clear,
                                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                            )
                    }
                    .buttonStyle(RecorderPlainPressButtonStyle())
                    .help(option.detail)
                    .accessibilityLabel(option.label)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(2)
            .background(RecorderStyle.well, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .onChange(of: layout) { _, _ in
            NotificationCenter.default.post(
                name: .recordingCameraLayoutDidChange,
                object: nil
            )
        }
    }
}

enum RecordingCameraLayoutApplication {
    static func apply(
        _ layout: RecordingCameraLayout,
        previewShape: RecordingCameraPreviewShape,
        to project: inout RecorderProject
    ) {
        var camera = project.camera
        var canvas = project.canvas
        camera.isFullscreen = false
        camera.isHidden = false
        camera.contentPosition = NormalizedPoint(x: 0.5, y: 0.5)
        camera.contentScale = 1

        switch layout {
        case .bubble:
            camera.shape = bubbleShape(for: previewShape)
            camera.position = NormalizedPoint(x: 0.96, y: 0.47)
            camera.size = 0.29
            camera.roundness = 0.5
            camera.borderWidth = 3
            camera.shadowStrength = 0.25
            canvas.contentPosition = NormalizedPoint(x: 0.5, y: 0.5)
            canvas.contentScale = 1
        case .splitHalf:
            camera.shape = .splitHalf
            camera.position = NormalizedPoint(x: 1, y: 0.5)
            camera.size = 1
            camera.roundness = 0
            camera.borderWidth = 0
            camera.shadowStrength = 0
            canvas.padding = 0
            canvas.screenFrame = .none
            canvas.borderWidth = 0
            canvas.contentPosition = NormalizedPoint(x: 0, y: 0.5)
            canvas.contentScale = 0.5
        case .splitTwoThirds:
            camera.shape = .splitThird
            camera.position = NormalizedPoint(x: 1, y: 0.5)
            camera.size = 1
            camera.roundness = 0
            camera.borderWidth = 0
            camera.shadowStrength = 0
            canvas.padding = 0
            canvas.screenFrame = .none
            canvas.borderWidth = 0
            canvas.contentPosition = NormalizedPoint(x: 0, y: 0.5)
            canvas.contentScale = 2.0 / 3.0
        case .cornerCard:
            camera.shape = .horizontal
            camera.position = NormalizedPoint(x: 0.96, y: 0.9)
            camera.size = 0.24
            camera.roundness = 0.4
            camera.borderWidth = 3
            camera.shadowStrength = 0.25
            canvas.contentPosition = NormalizedPoint(x: 0.5, y: 0.5)
            canvas.contentScale = 1
        }

        project.camera = camera
        project.canvas = canvas
    }

    private static func bubbleShape(
        for previewShape: RecordingCameraPreviewShape
    ) -> CameraShape {
        switch previewShape {
        case .circle: .circle
        case .roundedSquare: .square
        case .sourceAspect: .original
        }
    }
}
