import Foundation
import SwiftUI
import UIKit

struct DropMessage: Codable, Identifiable {
    let id: UUID
    let text: String
    let sender: String
    let time: String
}

final class AppState: ObservableObject {
    @Published var isServerRunning = false
    @Published var serverError: String?
    @Published var port: UInt16 = 8080
    @Published var wifiIP: String = "Checking..."
    @Published var files: [SharedFileItem] = []
    @Published var drops: [DropMessage] = []
    @Published var transferCount: Int = 0
    @Published var lastActivityText: String = "Waiting for PC connection..."
    @Published var lastClipboardSync: String = ""
    @Published var keepScreenAwake: Bool = true {
        didSet {
            UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
        }
    }

    private var server: LocalHTTPServer?
    private let timeFormatter: DateFormatter

    var serverURLString: String {
        "http://\(wifiIP):\(port)"
    }

    init() {
        timeFormatter = DateFormatter()
        timeFormatter.timeStyle = .short
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
        refreshNetworkInfo()
        refreshFiles()
    }

    func refreshNetworkInfo() {
        wifiIP = NetworkHelpers.getWiFiIPAddress() ?? "No Wi-Fi"
    }

    func refreshFiles() {
        files = FileStorageManager.shared.listFiles()
    }

    func startServer() {
        refreshNetworkInfo()
        let srv = LocalHTTPServer(port: port, appState: self)
        do {
            try srv.start()
            self.server = srv
        } catch {
            self.serverError = error.localizedDescription
            self.isServerRunning = false
        }
    }

    func stopServer() {
        server?.stop()
        server = nil
        isServerRunning = false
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
    }

    func clearDrops() {
        drops.removeAll()
    }
}
