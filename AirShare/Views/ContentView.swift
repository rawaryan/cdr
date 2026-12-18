import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Wi-Fi", systemImage: "wifi")
                }

            FilesView()
                .tabItem {
                    Label("Files", systemImage: "folder.fill")
                }

            DropView()
                .tabItem {
                    Label("Drop", systemImage: "paperplane.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(Color("AccentColor"))
    }
}
