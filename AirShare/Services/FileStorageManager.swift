import Foundation

struct SharedFileItem: Codable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    let sizeBytes: Int64
    let sizeFormatted: String
    let modified: String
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
            items.append(SharedFileItem(
                name: url.lastPathComponent,
                sizeBytes: size,
                sizeFormatted: NetworkHelpers.formatBytes(size),
                modified: dateFormatter.string(from: modDate)
            ))
        }
        return items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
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

    func importFile(from sourceURL: URL) throws {
        ensureDirectory()
        let didStart = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if didStart { sourceURL.stopAccessingSecurityScopedResource() }
        }
        let destination = uniqueURL(for: sourceURL.lastPathComponent)
        try fm.copyItem(at: sourceURL, to: destination)
    }

    func deleteFile(named name: String) {
        let safeName = (name as NSString).lastPathComponent
        let url = documentsDirectory.appendingPathComponent(safeName)
        try? fm.removeItem(at: url)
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
}
