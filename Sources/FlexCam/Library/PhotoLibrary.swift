import AppKit
import ImageIO

struct Capture {
    let cameraName: String
    let data: Data
}

struct Shot: Identifiable {
    let id = UUID()
    let cameraName: String
    let url: URL
    let thumbnail: CGImage?
}

/// Everything one press of the shutter produced: one photo per camera.
struct Moment: Identifiable {
    let id = UUID()
    let date: Date
    /// The pose, when the routine called it or detection recognized it.
    let label: String?
    let shots: [Shot]

    /// Labels are always pose titles, which stay English in every language.
    var pose: BodybuildingPose? { BodybuildingPose.allCases.first { $0.title == label } }
}

@MainActor
final class PhotoLibrary: ObservableObject {
    @Published private(set) var moments: [Moment] = []
    @Published private(set) var folder: URL
    @Published var lastError: String?

    private static let folderKey = "outputFolder"

    init() {
        if let path = UserDefaults.standard.string(forKey: Self.folderKey) {
            folder = URL(fileURLWithPath: path, isDirectory: true)
        } else {
            folder = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("FlexCam", isDirectory: true)
        }
    }

    func store(_ captures: [Capture], label: String?) {
        let folder = folder
        let date = Date()
        Task {
            do {
                let shots = try await Task.detached(priority: .userInitiated) {
                    try Self.write(captures, label: label, to: folder, at: date)
                }.value
                moments.insert(Moment(date: date, label: label, shots: shots), at: 0)
            } catch {
                lastError = error.localizedDescription
            }
        }
    }

    func trash(_ moment: Moment) {
        for shot in moment.shots {
            try? FileManager.default.trashItem(at: shot.url, resultingItemURL: nil)
        }
        moments.removeAll { $0.id == moment.id }
    }

    func reveal(_ moment: Moment) {
        NSWorkspace.shared.activateFileViewerSelecting(moment.shots.map(\.url))
    }

    func openFolder() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(folder)
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = folder
        panel.prompt = Strings.current.useFolder
        guard panel.runModal() == .OK, let url = panel.url else { return }
        folder = url
        UserDefaults.standard.set(url.path, forKey: Self.folderKey)
    }

    nonisolated static func thumbnail(of url: URL, maxPixel: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    nonisolated private static func write(_ captures: [Capture], label: String?, to folder: URL, at date: Date) throws -> [Shot] {
        let day = folder.appendingPathComponent(date.formatted(.iso8601.year().month().day()), isDirectory: true)
        try FileManager.default.createDirectory(at: day, withIntermediateDirectories: true)
        let prefix = ["FlexCam", timestamp(date), label].compactMap { $0 }.joined(separator: " ")
        return try captures.map { capture in
            let url = uniqueURL(in: day, base: "\(prefix) - \(sanitized(capture.cameraName))")
            try capture.data.write(to: url, options: .atomic)
            return Shot(cameraName: capture.cameraName, url: url, thumbnail: thumbnail(of: url, maxPixel: 320))
        }
    }

    nonisolated private static func timestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        return formatter.string(from: date)
    }

    nonisolated private static func sanitized(_ name: String) -> String {
        name.components(separatedBy: CharacterSet(charactersIn: "/:\\")).joined(separator: "-")
    }

    nonisolated private static func uniqueURL(in folder: URL, base: String) -> URL {
        var url = folder.appendingPathComponent(base).appendingPathExtension("jpg")
        var counter = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent("\(base) \(counter)").appendingPathExtension("jpg")
            counter += 1
        }
        return url
    }
}
