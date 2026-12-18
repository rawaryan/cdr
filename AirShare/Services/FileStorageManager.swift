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
    private let appGroupId = "group.com.airtransfer.local"

    private var dirSource: DispatchSourceFileSystemObject?
    private var dirFD: Int32 = -1
    private var debounceWorkItem: DispatchWorkItem?
    var onDirectoryChange: (() -> Void)?

    private init() {
        dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .short
        dateFormatter.timeStyle = .short
        ensureDirectory(documentsDirectory)
        startWatchingDocuments()
    }

    deinit {
        stopWatchingDocuments()
    }

    var documentsDirectory: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func targetDirectory(subfolder: String) -> URL {
        let clean = subfolder
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "..", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/\\"))
        guard !clean.isEmpty else { return documentsDirectory }
        let dir = documentsDirectory.appendingPathComponent(clean, isDirectory: true)
        ensureDirectory(dir)
        return dir
    }

    private func ensureDirectory(_ url: URL) {
        if !fm.fileExists(atPath: url.path) {
            try? fm.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    // MARK: - Directory Watcher (instant sync with iOS Files app)

    func startWatchingDocuments() {
        stopWatchingDocuments()
        ensureDirectory(documentsDirectory)
        let fd = open(documentsDirectory.path, O_EVTONLY)
        guard fd >= 0 else { return }
        dirFD = fd
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .delete, .rename, .extend, .attrib],
            queue: DispatchQueue.global(qos: .utility)
        )
        source.setEventHandler { [weak self] in
            self?.scheduleDirectoryNotify()
        }
        source.setCancelHandler { [weak self] in
            if let fd = self?.dirFD, fd >= 0 {
                close(fd)
                self?.dirFD = -1
            }
        }
        source.resume()
        dirSource = source
    }

    func stopWatchingDocuments() {
        dirSource?.cancel()
        dirSource = nil
    }

    private func scheduleDirectoryNotify() {
        debounceWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.onDirectoryChange?()
        }
        debounceWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: item)
    }

    // MARK: - App Group Incoming (Share Extension)

    @discardableResult
    func importFromAppGroupIfNeeded(subfolder: String) -> Int {
        guard let containerURL = fm.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else {
            return 0
        }
        let incomingDir = containerURL.appendingPathComponent("Incoming", isDirectory: true)
        guard let urls = try? fm.contentsOfDirectory(at: incomingDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]),
              !urls.isEmpty else {
            return 0
        }
        let destFolder = targetDirectory(subfolder: subfolder)
        var moved = 0
        for url in urls {
            let dest = uniqueURL(in: destFolder, for: url.lastPathComponent)
            do {
                try fm.moveItem(at: url, to: dest)
                moved += 1
            } catch {
                if (try? fm.copyItem(at: url, to: dest)) != nil {
                    try? fm.removeItem(at: url)
                    moved += 1
                }
            }
        }
        return moved
    }

    // MARK: - File Operations

    func listFiles() -> [SharedFileItem] {
        ensureDirectory(documentsDirectory)
        guard let enumerator = fm.enumerator(
            at: documentsDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let rootPath = documentsDirectory.standardizedFileURL.path
        var items: [SharedFileItem] = []

        for case let url as URL in enumerator {
            let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey])
            if values?.isDirectory == true { continue }

            let fullPath = url.standardizedFileURL.path
            var relativeName = fullPath
            if fullPath.hasPrefix(rootPath + "/") {
                relativeName = String(fullPath.dropFirst(rootPath.count + 1))
            } else {
                relativeName = url.lastPathComponent
            }

            let size = Int64(values?.fileSize ?? 0)
            let modDate = values?.contentModificationDate ?? Date()
            let ext = url.pathExtension.lowercased()
            items.append(SharedFileItem(
                name: relativeName,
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

    func fileURL(for relativeName: String) -> URL? {
        let sanitized = relativeName.replacingOccurrences(of: "..", with: "").trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = documentsDirectory.appendingPathComponent(sanitized)
        return fm.fileExists(atPath: url.path) ? url : nil
    }

    func saveFile(data: Data, named name: String, subfolder: String = "") throws {
        let folder = targetDirectory(subfolder: subfolder)
        let safeName = (name as NSString).lastPathComponent
        let destination = uniqueURL(in: folder, for: safeName)
        try data.write(to: destination, options: .atomic)
    }

    func moveTempFile(from tempURL: URL, named name: String, subfolder: String = "") throws {
        let folder = targetDirectory(subfolder: subfolder)
        let safeName = (name as NSString).lastPathComponent
        let destination = uniqueURL(in: folder, for: safeName)
        do {
            try fm.moveItem(at: tempURL, to: destination)
        } catch {
            try fm.copyItem(at: tempURL, to: destination)
            try? fm.removeItem(at: tempURL)
        }
    }

    func importFile(from sourceURL: URL, preferredName: String? = nil, subfolder: String = "") throws {
        let folder = targetDirectory(subfolder: subfolder)
        let didStart = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if didStart { sourceURL.stopAccessingSecurityScopedResource() }
        }
        let targetName = (preferredName ?? sourceURL.lastPathComponent)
        let safeName = (targetName as NSString).lastPathComponent
        let destination = uniqueURL(in: folder, for: safeName)
        try fm.copyItem(at: sourceURL, to: destination)
    }

    func deleteFile(named relativeName: String) {
        guard let url = fileURL(for: relativeName) else { return }
        try? fm.removeItem(at: url)
    }

    func deleteAllFiles(progress: ((Double) -> Void)? = nil) {
        let files = listFiles()
        let total = max(files.count, 1)
        for (idx, item) in files.enumerated() {
            if let url = fileURL(for: item.name) {
                try? fm.removeItem(at: url)
            }
            progress?(Double(idx + 1) / Double(total))
        }
    }

    private func uniqueURL(in folder: URL, for filename: String) -> URL {
        let base = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        var candidate = folder.appendingPathComponent(filename)
        var counter = 1
        while fm.fileExists(atPath: candidate.path) {
            let newName = ext.isEmpty ? "\(base) (\(counter))" : "\(base) (\(counter)).\(ext)"
            candidate = folder.appendingPathComponent(newName)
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
