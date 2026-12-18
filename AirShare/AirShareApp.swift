import SwiftUI

@main
struct AirShareApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onAppear {
                    if !appState.isServerRunning {
                        appState.startServer()
                    }
                }
        }
    }
}
