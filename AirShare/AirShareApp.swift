import SwiftUI

@main
struct AirShareApp: App {
    @StateObject private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onChange(of: scenePhase) { phase in
                    switch phase {
                    case .active:
                        appState.syncIncomingShareExtensionFiles()
                        appState.refreshNetworkInfo()
                        appState.refreshFiles(notifyClients: true)
                    case .background:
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
