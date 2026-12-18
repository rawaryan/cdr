import Foundation

struct SharedFileItem: Codable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    let ext: String
    let category: String
    let sizeBytes: Int64
    let sizeFormatted: String
    let modified: String
    let modifiedTimestamp: Double
}

final class FileStorageManager {
    static let shared = FileStorageManager()
    private let fm = FileManager.default
    private let dateFormatter: DateFormatter

    private init() {
        dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .short
        dateFormatter.timeStyle = .short
        ensureDirectory()
    }

    var documentsDirectory: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private func ensureDirectory() {
        if !fm.fileExists(atPath: documentsDirectory.path) {
            try? fm.createDirectory(at: documentsDirectory, withIntermediateDirectories: true)
        }
    }

    func listFiles() -> [SharedFileItem] {
        ensureDirectory()
        guard let urls = try? fm.contentsOfDirectory(
            at: documentsDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var items: [SharedFileItem] = []
        for url in urls {
            let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey])
            if values?.isDirectory == true { continue }
            let size = Int64(values?.fileSize ?? 0)
            let modDate = values?.contentModificationDate ?? Date()
            let ext = url.pathExtension.lowercased()
            items.append(SharedFileItem(
                name: url.lastPathComponent,
                ext: ext,
                category: Self.category(for: ext),
                sizeBytes: size,
                sizeFormatted: NetworkHelpers.formatBytes(size),
                modified: dateFormatter.string(from: modDate),
                modifiedTimestamp: modDate.timeIntervalSince1970
            ))
        }
        return items.sorted { $0.modifiedTimestamp > $1.modifiedTimestamp }
    }

    func fileURL(for name: String) -> URL? {
        let safeName = (name as NSString).lastPathComponent
        let url = documentsDirectory.appendingPathComponent(safeName)
        return fm.fileExists(atPath: url.path) ? url : nil
    }

    func saveFile(data: Data, named name: String) throws {
        ensureDirectory()
        let safeName = (name as NSString).lastPathComponent
        let destination = uniqueURL(for: safeName)
        try data.write(to: destination, options: .atomic)
    }

    func moveTempFile(from tempURL: URL, named name: String) throws {
        ensureDirectory()
        let safeName = (name as NSString).lastPathComponent
        let destination = uniqueURL(for: safeName)
        do {
            try fm.moveItem(at: tempURL, to: destination)
        } catch {
            try fm.copyItem(at: tempURL, to: destination)
            try? fm.removeItem(at: tempURL)
        }
    }

    func importFile(from sourceURL: URL, preferredName: String? = nil) throws {
        ensureDirectory()
        let didStart = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if didStart { sourceURL.stopAccessingSecurityScopedResource() }
        }
        let targetName = (preferredName ?? sourceURL.lastPathComponent)
        let safeName = (targetName as NSString).lastPathComponent
        let destination = uniqueURL(for: safeName)
        try fm.copyItem(at: sourceURL, to: destination)
    }

    func deleteFile(named name: String) {
        let safeName = (name as NSString).lastPathComponent
        let url = documentsDirectory.appendingPathComponent(safeName)
        try? fm.removeItem(at: url)
    }

    func deleteAllFiles() {
        ensureDirectory()
        guard let urls = try? fm.contentsOfDirectory(at: documentsDirectory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else {
            return
        }
        for url in urls {
            try? fm.removeItem(at: url)
        }
    }

    private func uniqueURL(for filename: String) -> URL {
        let base = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        var candidate = documentsDirectory.appendingPathComponent(filename)
        var counter = 1
        while fm.fileExists(atPath: candidate.path) {
            let newName = ext.isEmpty ? "\(base) (\(counter))" : "\(base) (\(counter)).\(ext)"
            candidate = documentsDirectory.appendingPathComponent(newName)
            counter += 1
        }
        return candidate
    }

    static func category(for ext: String) -> String {
        switch ext {
        case "jpg", "jpeg", "png", "gif", "webp", "heic", "svg", "bmp":
            return "image"
        case "mp4", "mov", "m4v", "avi", "mkv", "webm":
            return "video"
        case "mp3", "m4a", "wav", "aac", "flac", "ogg":
            return "audio"
        case "pdf":
            return "pdf"
        case "zip", "rar", "7z", "tar", "gz", "ipa":
            return "archive"
        case "swift", "js", "ts", "py", "html", "css", "json", "xml", "yml", "yaml":
            return "code"
        case "txt", "md", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "csv":
            return "doc"
        default:
            return "file"
        }
    }
}
