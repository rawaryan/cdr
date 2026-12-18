import SwiftUI
import UIKit

@main
struct AirShareApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var appLock = AppLockManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environmentObject(appState)

                if appLock.isLocked {
                    AppLockView()
                        .transition(.opacity)
                        .zIndex(99)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: appLock.isLocked)
            .onOpenURL { url in
                if url.scheme == "airtransfer" {
                    importPasteboardHandoffIfNeeded()
                    return
                }
                guard url.isFileURL else { return }
                let folder = appState.defaultSaveFolder
                Task.detached(priority: .userInitiated) {
                    if (try? FileStorageManager.shared.importFile(from: url, subfolder: folder)) != nil {
                        await MainActor.run {
                            appState.notifyFilesChanged()
                        }
                    }
                }
            }
            .onChange(of: scenePhase) { phase in
                switch phase {
                case .active:
                    importPasteboardHandoffIfNeeded()
                    appState.syncIncomingShareExtensionFiles()
                    appState.refreshNetworkInfo()
                    appState.refreshFiles(notifyClients: true)
                case .background:
                    appLock.lockIfNeeded()
                    if appState.isServerRunning && appState.keepRunningInBackground {
                        BackgroundKeepAliveManager.shared.beginBackgroundTaskIfNeeded()
                    }
                default:
                    break
                }
            }
        }
    }

    private func importPasteboardHandoffIfNeeded() {
        let pbName = UIPasteboard.Name("com.airtransfer.handoff")
        guard let pb = UIPasteboard(name: pbName, create: false), !pb.items.isEmpty else {
            return
        }
        let items = pb.items
        pb.items = []
        let folder = appState.defaultSaveFolder
        Task.detached(priority: .userInitiated) {
            var saved = 0
            for entry in items {
                let name = (entry["com.airtransfer.filename"] as? String) ?? "Shared_\(Int(Date().timeIntervalSince1970))"
                if let data = entry["com.airtransfer.filedata"] as? Data {
                    if (try? FileStorageManager.shared.saveFile(data: data, named: name, subfolder: folder)) != nil {
                        saved += 1
                    }
                }
            }
            if saved > 0 {
                await MainActor.run {
                    appState.notifyFilesChanged()
                }
            }
        }
    }
}
