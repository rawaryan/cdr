import Foundation
import SwiftUI
import UIKit
import Security

struct DropMessage: Codable, Identifiable {
    let id: UUID
    let text: String
    let sender: String
    let time: String
}

struct ServerAuthSnapshot {
    let requirePassword: Bool
    let username: String
    let password: String
    let useCryptoToken: Bool
    let cryptoToken: String
    let tokenRequiresAuth: Bool
}

final class AppState: ObservableObject {
    @Published var isServerRunning = false
    @Published var serverError: String?
    @Published var wifiIP: String = "Checking..."
    @Published var files: [SharedFileItem] = []
    @Published var drops: [DropMessage] = []
    @Published var transferCount: Int = 0
    @Published var lastActivityText: String = "Server is off"
    @Published var lastClipboardSync: String = ""
    @Published var cleanProgress: Double? = nil

    // Persisted Settings
    @AppStorage("serverPort") var port: Int = 8080
    @AppStorage("requirePassword") var requirePassword: Bool = false
    @AppStorage("authUsername") var authUsername: String = "admin"
    @AppStorage("authPassword") var authPassword: String = ""
    @AppStorage("useCryptoToken") var useCryptoToken: Bool = false
    @AppStorage("cryptoToken") var cryptoToken: String = ""
    @AppStorage("tokenRequiresAuth") var tokenRequiresAuth: Bool = false
    @AppStorage("defaultSaveFolder") var defaultSaveFolder: String = ""
    @AppStorage("keepRunningInBackground") var keepRunningInBackground: Bool = true {
        didSet {
            if isServerRunning {
                if keepRunningInBackground {
                    BackgroundKeepAliveManager.shared.start()
                } else {
                    BackgroundKeepAliveManager.shared.stop()
                }
            }
        }
    }
    @AppStorage("keepScreenAwake") var keepScreenAwake: Bool = true {
        didSet {
            UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
        }
    }

    private var server: LocalHTTPServer?
    private let timeFormatter: DateFormatter

    var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.2.0"
    }

    var effectivePort: UInt16 {
        let clamped = min(max(port, 1024), 65535)
        return UInt16(clamped)
    }

    var baseURLString: String {
        "http://\(wifiIP):\(effectivePort)"
    }

    var serverURLString: String {
        if useCryptoToken, !cryptoToken.isEmpty {
            return "\(baseURLString)/?token=\(cryptoToken)"
        }
        return baseURLString
    }

    var authSnapshot: ServerAuthSnapshot {
        ServerAuthSnapshot(
            requirePassword: requirePassword,
            username: authUsername,
            password: authPassword,
            useCryptoToken: useCryptoToken,
            cryptoToken: cryptoToken,
            tokenRequiresAuth: tokenRequiresAuth
        )
    }

    init() {
        timeFormatter = DateFormatter()
        timeFormatter.timeStyle = .short
        if cryptoToken.isEmpty {
            cryptoToken = Self.generateCryptoToken()
        }
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
        FileStorageManager.shared.onDirectoryChange = { [weak self] in
            self?.refreshFiles(notifyClients: true)
        }
        syncIncomingShareExtensionFiles()
        refreshNetworkInfo()
        refreshFiles()
    }

    func syncIncomingShareExtensionFiles() {
        let folder = defaultSaveFolder
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let moved = FileStorageManager.shared.importFromAppGroupIfNeeded(subfolder: folder)
            if moved > 0 {
                self?.refreshFiles(notifyClients: true)
            }
        }
    }

    static func generateCryptoToken(byteCount: Int = 16) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        if status == errSecSuccess {
            return bytes.map { String(format: "%02x", $0) }.joined()
        }
        return UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    }

    func regenerateCryptoToken() {
        cryptoToken = Self.generateCryptoToken()
        objectWillChange.send()
    }

    func refreshNetworkInfo() {
        wifiIP = NetworkHelpers.getWiFiIPAddress() ?? "No Wi-Fi"
    }

    func refreshFiles(notifyClients: Bool = false) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let loaded = FileStorageManager.shared.listFiles()
            DispatchQueue.main.async {
                self?.files = loaded
                if notifyClients {
                    self?.server?.broadcastEvent("files")
                }
            }
        }
    }

    func notifyFilesChanged() {
        refreshFiles(notifyClients: true)
    }

    func cleanAllFilesWithProgress() {
        cleanProgress = 0.05
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            FileStorageManager.shared.deleteAllFiles { progress in
                DispatchQueue.main.async {
                    self?.cleanProgress = progress
                }
            }
            DispatchQueue.main.async {
                self?.cleanProgress = nil
                self?.lastActivityText = "Cleaned all shared files"
                self?.notifyFilesChanged()
            }
        }
    }

    func startServer() {
        refreshNetworkInfo()
        let srv = LocalHTTPServer(port: effectivePort, appState: self)
        do {
            try srv.start()
            self.server = srv
            self.lastActivityText = "Listening on port \(effectivePort)"
            if keepRunningInBackground {
                BackgroundKeepAliveManager.shared.start()
            }
        } catch {
            self.serverError = error.localizedDescription
            self.isServerRunning = false
        }
    }

    func stopServer() {
        server?.stop()
        server = nil
        isServerRunning = false
        lastActivityText = "Server stopped"
        BackgroundKeepAliveManager.shared.stop()
    }

    func restartServerIfNeeded() {
        if isServerRunning {
            stopServer()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.startServer()
            }
        }
    }

    func toggleServer() {
        if isServerRunning {
            stopServer()
        } else {
            startServer()
        }
    }

    func addDrop(text: String, sender: String) {
        let item = DropMessage(
            id: UUID(),
            text: text,
            sender: sender,
            time: timeFormatter.string(from: Date())
        )
        drops.insert(item, at: 0)
        server?.broadcastEvent("drops")
    }

    func clearDrops() {
        drops.removeAll()
        server?.broadcastEvent("drops")
    }
}
