import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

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
    @State private var showCleanConfirm = false
    @State private var statusBanner: String?

    var body: some View {
        NavigationStack {
            List {
                if let cleanProg = appState.cleanProgress {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Cleaning shared files... \(Int(cleanProg * 100))%")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.red)
                            ProgressView(value: cleanProg)
                                .tint(.red)
                        }
                    }
                } else if isImporting {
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
                        Text("Add files here, drop them in iOS Files → AirTransfer, or upload from your PC.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                } else {
                    Section {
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
                    } header: {
                        Text("Shared Folder (\(appState.files.count))")
                    } footer: {
                        Text("Files here are stored in On My iPhone → AirTransfer. Deleting or cleaning them frees app storage without touching your original Photos Library.")
                    }
                }
            }
            .navigationTitle("Files")
            .onAppear {
                appState.syncIncomingShareExtensionFiles()
                appState.refreshFiles()
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        appState.refreshFiles()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }

                    if !appState.files.isEmpty {
                        Button(role: .destructive) {
                            showCleanConfirm = true
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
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
            .confirmationDialog(
                "Clean all \(appState.files.count) shared files?",
                isPresented: $showCleanConfirm,
                titleVisibility: .visible
            ) {
                Button("Clean All Shared Files", role: .destructive) {
                    appState.cleanAllFilesWithProgress()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This only removes copies inside AirTransfer. Your original iPhone Photos Library will not be affected.")
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.item],
                allowsMultipleSelection: true
            ) { result in
                if case .success(let urls) = result {
                    isImporting = true
                    let folder = appState.defaultSaveFolder
                    Task.detached(priority: .userInitiated) {
                        var count = 0
                        for url in urls {
                            if (try? FileStorageManager.shared.importFile(from: url, subfolder: folder)) != nil {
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
                let folder = appState.defaultSaveFolder
                Task.detached(priority: .userInitiated) {
                    var imported = 0
                    await withTaskGroup(of: Bool.self) { group in
                        for item in items {
                            let localId = item.itemIdentifier
                            group.addTask {
                                if let picked = try? await item.loadTransferable(type: PickedMediaFile.self) {
                                    let exactName = localId.flatMap { PhotoLibraryManager.originalFilename(forLocalIdentifier: $0) } ?? picked.filename
                                    do {
                                        try FileStorageManager.shared.moveTempFile(
                                            from: picked.url,
                                            named: exactName,
                                            subfolder: folder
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
