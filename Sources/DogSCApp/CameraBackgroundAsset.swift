import Foundation

/// Stable app-owned copy for the next recording. Project preparation copies
/// this file into the project package so a moved project keeps its background.
enum CameraBackgroundAsset {
    static var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DogSC/CameraBackgrounds", isDirectory: true)
    }

    static func retain(from sourceURL: URL) throws -> URL {
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        let fileExtension = sourceURL.pathExtension.isEmpty
            ? "png"
            : sourceURL.pathExtension.lowercased()
        let destination = directory
            .appendingPathComponent("camera-background-\(UUID().uuidString)")
            .appendingPathExtension(fileExtension)
        try FileManager.default.copyItem(at: sourceURL, to: destination)
        return destination
    }
}
