import AppKit
import UniformTypeIdentifiers

enum EditorImportFileTypes {
    // UTType(filenameExtension:) defaults to conformance to public.data.
    // Project packages conform to com.apple.package, so use their declared types.
    static let recordingProject = UTType(
        exportedAs: "com.araystudio.project",
        conformingTo: .package
    )
    static let legacyRecordingProject = UTType(
        importedAs: "cn.laogou.dogsc-project",
        conformingTo: .package
    )

    @MainActor static func configure(_ panel: NSOpenPanel, extensions: [String]) {
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.treatsFilePackagesAsDirectories = false
        panel.allowedContentTypes = extensions.compactMap { ext in
            if ext == ProjectStore.projectPackageExtension {
                return recordingProject
            }
            if ProjectStore.legacyProjectPackageExtensions.contains(ext) {
                return legacyRecordingProject
            }
            return UTType(filenameExtension: ext)
        }
    }
}

/// Shared entry point for project/media imports.
@MainActor
enum EditorImportFilePicker {
    static func choose(directory: URL?, extensions: [String], completion: @escaping @MainActor ([URL]) -> Void) {
        AppFilePanel.open(configure: { panel in
            panel.directoryURL = directory
            panel.allowsMultipleSelection = true
            EditorImportFileTypes.configure(panel, extensions: extensions)
        }) { urls in
            if let urls { completion(urls) }
        }
    }
}
