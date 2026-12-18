import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct FilesView: View {
    @EnvironmentObject var appState: AppState
    @State private var showFileImporter = false
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var statusBanner: String?

    var body: some View {
        NavigationStack {
            List {
                if let banner = statusBanner {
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
                            HStack {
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
                                    appState.refreshFiles()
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
                    PhotosPicker(selection: $selectedPhotoItems, maxSelectionCount: 20) {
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
                    for url in urls {
                        try? FileStorageManager.shared.importFile(from: url)
                    }
                    appState.refreshFiles()
                    showBanner("Imported \(urls.count) file(s)")
                }
            }
            .onChange(of: selectedPhotoItems) { items in
                guard !items.isEmpty else { return }
                Task {
                    var imported = 0
                    for (idx, item) in items.enumerated() {
                        if let data = try? await item.loadTransferable(type: Data.self) {
                            let ext = item.supportedContentTypes.first?.preferredFilenameExtension ?? "jpg"
                            let name = "Media_\(Int(Date().timeIntervalSince1970))_\(idx).\(ext)"
                            try? FileStorageManager.shared.saveFile(data: data, named: name)
                            imported += 1
                        }
                    }
                    await MainActor.run {
                        selectedPhotoItems = []
                        appState.refreshFiles()
                        if imported > 0 {
                            showBanner("Added \(imported) photo/video file(s) to shared folder")
                        }
                    }
                }
            }
        }
    }

    private func showBanner(_ msg: String) {
        statusBanner = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            statusBanner = nil
        }
    }
}
