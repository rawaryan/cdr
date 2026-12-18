import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

/// Streams picked photos/videos directly via file URL instead of loading huge Data buffers into RAM.
struct PickedMediaFile: Transferable {
    let url: URL
    let filename: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .item) { item in
            SentTransferredFile(item.url)
        } importing: { received in
            let originalName = received.file.lastPathComponent.isEmpty ? "Media_\(Int(Date().timeIntervalSince1970))" : received.file.lastPathComponent
            let tempCopy = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + "_" + originalName)
            try FileManager.default.copyItem(at: received.file, to: tempCopy)
            return Self(url: tempCopy, filename: originalName)
        }
    }
}

struct FilesView: View {
    @EnvironmentObject var appState: AppState
    @State private var showFileImporter = false
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var isImporting = false
    @State private var statusBanner: String?

    var body: some View {
        NavigationStack {
            List {
                if isImporting {
                    Section {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Importing to shared folder...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else if let banner = statusBanner {
                    Section {
                        Text(banner)
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }

                if appState.files.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "folder.badge.plus")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("No Shared Files")
                            .font(.headline)
                        Text("Add files from iPhone or upload them from your PC browser.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                } else {
                    Section("Shared Folder (\(appState.files.count))") {
                        ForEach(appState.files) { file in
                            HStack(spacing: 12) {
                                Image(systemName: iconName(for: file.category))
                                    .font(.title3)
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 28)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(file.name)
                                        .font(.body.weight(.medium))
                                        .lineLimit(1)
                                    Text("\(file.sizeFormatted) • \(file.modified)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if let url = FileStorageManager.shared.fileURL(for: file.name) {
                                    ShareLink(item: url) {
                                        Image(systemName: "square.and.arrow.up")
                                    }
                                    .buttonStyle(.borderless)
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    FileStorageManager.shared.deleteFile(named: file.name)
                                    appState.notifyFilesChanged()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Files")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        appState.refreshFiles()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    PhotosPicker(selection: $selectedPhotoItems, maxSelectionCount: 30) {
                        Image(systemName: "photo.badge.plus")
                    }
                    Button {
                        showFileImporter = true
                    } label: {
                        Image(systemName: "doc.badge.plus")
                    }
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.item],
                allowsMultipleSelection: true
            ) { result in
                if case .success(let urls) = result {
                    isImporting = true
                    Task.detached(priority: .userInitiated) {
                        var count = 0
                        for url in urls {
                            if (try? FileStorageManager.shared.importFile(from: url)) != nil {
                                count += 1
                            }
                        }
                        await MainActor.run {
                            isImporting = false
                            appState.notifyFilesChanged()
                            if count > 0 {
                                showBanner("Added \(count) file(s) — synced with PC")
                            }
                        }
                    }
                }
            }
            .onChange(of: selectedPhotoItems) { items in
                guard !items.isEmpty else { return }
                isImporting = true
                Task.detached(priority: .userInitiated) {
                    var imported = 0
                    await withTaskGroup(of: Bool.self) { group in
                        for item in items {
                            group.addTask {
                                if let picked = try? await item.loadTransferable(type: PickedMediaFile.self) {
                                    do {
                                        try FileStorageManager.shared.moveTempFile(
                                            from: picked.url,
                                            named: picked.filename
                                        )
                                        return true
                                    } catch {
                                        try? FileManager.default.removeItem(at: picked.url)
                                    }
                                }
                                return false
                            }
                        }
                        for await ok in group where ok {
                            imported += 1
                        }
                    }
                    await MainActor.run {
                        selectedPhotoItems = []
                        isImporting = false
                        appState.notifyFilesChanged()
                        if imported > 0 {
                            showBanner("Added \(imported) media file(s) — synced with PC")
                        }
                    }
                }
            }
        }
    }

    private func iconName(for category: String) -> String {
        switch category {
        case "image": return "photo"
        case "video": return "video"
        case "audio": return "music.note"
        case "pdf": return "doc.richtext"
        case "archive": return "archivebox"
        case "code": return "chevron.left.forwardslash.chevron.right"
        case "doc": return "doc.text"
        default: return "doc"
        }
    }

    private func showBanner(_ msg: String) {
        statusBanner = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            statusBanner = nil
        }
    }
}
