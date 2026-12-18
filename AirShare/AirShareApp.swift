import SwiftUI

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
}
