import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private let appGroupId = "group.com.airtransfer.local"
    private let handoffPasteboardName = UIPasteboard.Name("com.airtransfer.handoff")
    private let maxHandoffBytes = 35 * 1024 * 1024 // 35 MB safe limit for Share Extension RAM

    private let statusLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .large)
    private let openAppButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        processSharedItems()
    }

    private func setupUI() {
        view.backgroundColor = UIColor.systemBackground
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.startAnimating()

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = "Sending to AirTransfer..."
        statusLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0

        openAppButton.translatesAutoresizingMaskIntoConstraints = false
        openAppButton.setTitle("Open AirTransfer to Save", for: .normal)
        openAppButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        openAppButton.backgroundColor = UIColor.systemGreen
        openAppButton.setTitleColor(.white, for: .normal)
        openAppButton.layer.cornerRadius = 12
        openAppButton.contentEdgeInsets = UIEdgeInsets(top: 12, left: 20, bottom: 12, right: 20)
        openAppButton.isHidden = true
        openAppButton.addTarget(self, action: #selector(openMainAppTapped), for: .touchUpInside)

        view.addSubview(spinner)
        view.addSubview(statusLabel)
        view.addSubview(openAppButton)

        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -28),
            statusLabel.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 16),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            openAppButton.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 20),
            openAppButton.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    private func processSharedItems() {
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        let group = DispatchGroup()
        var savedCount = 0
        var handoffPayloads: [[String: Any]] = []
        var skippedLargeCount = 0
        let lock = NSLock()

        let incomingDir: URL? = {
            guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else {
                return nil
            }
            let dir = containerURL.appendingPathComponent("Incoming", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        }()

        for item in items {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.item.identifier) {
                    group.enter()
                    provider.loadFileRepresentation(forTypeIdentifier: UTType.item.identifier) { url, _ in
                        guard let url = url else {
                            group.leave()
                            return
                        }
                        if let incomingDir = incomingDir {
                            let dest = Self.uniqueDestination(in: incomingDir, filename: url.lastPathComponent)
                            if (try? FileManager.default.copyItem(at: url, to: dest)) != nil {
                                lock.lock(); savedCount += 1; lock.unlock()
                            }
                            group.leave()
                        } else {
                            let originalName = url.lastPathComponent
                            let tempCopy = FileManager.default.temporaryDirectory
                                .appendingPathComponent(UUID().uuidString + "_" + originalName)
                            do {
                                try FileManager.default.copyItem(at: url, to: tempCopy)
                                self.uploadToLocalServer(fileURL: tempCopy, originalName: originalName) { ok in
                                    if ok {
                                        try? FileManager.default.removeItem(at: tempCopy)
                                        lock.lock(); savedCount += 1; lock.unlock()
                                    } else {
                                        // Server is OFF: fallback to Pasteboard handoff for files <= 35 MB
                                        let size = (try? FileManager.default.attributesOfItem(atPath: tempCopy.path)[.size] as? Int) ?? 0
                                        if size > 0 && size <= self.maxHandoffBytes, let data = try? Data(contentsOf: tempCopy) {
                                            lock.lock()
                                            handoffPayloads.append(["name": originalName, "data": data])
                                            lock.unlock()
                                        } else {
                                            lock.lock(); skippedLargeCount += 1; lock.unlock()
                                        }
                                        try? FileManager.default.removeItem(at: tempCopy)
                                    }
                                    group.leave()
                                }
                            } catch {
                                group.leave()
                            }
                        }
                    }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    group.enter()
                    provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { data, _ in
                        if let text = data as? String {
                            let name = "SharedNote_\(Int(Date().timeIntervalSince1970)).txt"
                            let textData = Data(text.utf8)
                            if let incomingDir = incomingDir {
                                let dest = Self.uniqueDestination(in: incomingDir, filename: name)
                                if (try? textData.write(to: dest)) != nil {
                                    lock.lock(); savedCount += 1; lock.unlock()
                                }
                                group.leave()
                            } else {
                                let temp = FileManager.default.temporaryDirectory.appendingPathComponent(name)
                                try? textData.write(to: temp)
                                self.uploadToLocalServer(fileURL: temp, originalName: name) { ok in
                                    try? FileManager.default.removeItem(at: temp)
                                    if ok {
                                        lock.lock(); savedCount += 1; lock.unlock()
                                    } else {
                                        lock.lock()
                                        handoffPayloads.append(["name": name, "data": textData])
                                        lock.unlock()
                                    }
                                    group.leave()
                                }
                            }
                        } else {
                            group.leave()
                        }
                    }
                }
            }
        }

        group.notify(queue: .main) {
            if savedCount > 0 {
                self.finish(message: "Added \(savedCount) item(s) to AirTransfer!")
            } else if !handoffPayloads.isEmpty {
                let pb = UIPasteboard(name: self.handoffPasteboardName, create: true)
                pb?.items = handoffPayloads.compactMap { entry in
                    guard let name = entry["name"] as? String, let data = entry["data"] as? Data else { return nil }
                    return [
                        "com.airtransfer.filename": name,
                        "com.airtransfer.filedata": data
                    ]
                }
                self.spinner.stopAnimating()
                self.statusLabel.text = "Ready to save \(handoffPayloads.count) item(s). Tap below to open AirTransfer:"
                self.openAppButton.isHidden = false
                self.tryOpenMainApp()
            } else if skippedLargeCount > 0 {
                self.finish(message: "Large file (>35MB): Start AirTransfer server or use 'Open in AirTransfer'.")
            } else {
                self.finish(message: "Start AirTransfer server or use 'Open in AirTransfer' to import.")
            }
        }
    }

    @objc private func openMainAppTapped() {
        tryOpenMainApp()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
        }
    }

    private func tryOpenMainApp() {
        guard let url = URL(string: "airtransfer://import-handoff") else { return }
        var responder: UIResponder? = self
        while let r = responder {
            if let app = r as? UIApplication {
                app.open(url, options: [:], completionHandler: nil)
                return
            }
            responder = r.next
        }
        extensionContext?.open(url, completionHandler: nil)
    }

    private func uploadToLocalServer(fileURL: URL, originalName: String, completion: @escaping (Bool) -> Void) {
        let encoded = originalName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "SharedFile"
        let portsToTry = [1111, 8080, 8000, 8888, 9090, 3000]
        tryUpload(fileURL: fileURL, encodedName: encoded, ports: portsToTry, index: 0, completion: completion)
    }

    private func tryUpload(fileURL: URL, encodedName: String, ports: [Int], index: Int, completion: @escaping (Bool) -> Void) {
        guard index < ports.count,
              let url = URL(string: "http://127.0.0.1:\(ports[index])/api/upload?name=\(encodedName)") else {
            completion(false)
            return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("1", forHTTPHeaderField: "X-AirTransfer-ShareExt")
        req.timeoutInterval = 1.8
        URLSession.shared.uploadTask(with: req, fromFile: fileURL) { _, response, error in
            if error == nil, let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                completion(true)
            } else {
                self.tryUpload(fileURL: fileURL, encodedName: encodedName, ports: ports, index: index + 1, completion: completion)
            }
        }.resume()
    }

    private func finish(message: String) {
        spinner.stopAnimating()
        statusLabel.text = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            self.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
        }
    }

    private static func uniqueDestination(in folder: URL, filename: String) -> URL {
        let base = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        var candidate = folder.appendingPathComponent(filename)
        var i = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            let next = ext.isEmpty ? "\(base) (\(i))" : "\(base) (\(i)).\(ext)"
            candidate = folder.appendingPathComponent(next)
            i += 1
        }
        return candidate
    }
}
